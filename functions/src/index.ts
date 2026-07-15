import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore, FieldValue} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {setGlobalOptions} from "firebase-functions/v2";
import {onDocumentUpdated} from "firebase-functions/v2/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {updatePersonalization} from "./personalization";
import {retrainGlobalModel} from "./retrain";

initializeApp();

const REGION = process.env.FUNCTION_REGION ?? "us-central1";
setGlobalOptions({region: REGION, maxInstances: 10});

export const onBrewFeedback = onDocumentUpdated(
  {
    document: "users/{uid}/brewRequests/{requestId}",
    region: REGION,
    retry: true,
  },
  async (event) => {
    const change = event.data;
    if (!change) {
      logger.error("Feedback trigger received no document snapshots", {params: event.params});
      throw new Error("Missing Firestore change snapshots");
    }
    const before = change.before.data();
    const after = change.after.data();
    const quickRating = after.quickRating;
    if (
      before.status === "completed" ||
      after.status !== "completed" ||
      (quickRating !== "up" && quickRating !== "down")
    ) {
      return;
    }

    const {uid, requestId} = event.params;
    try {
      const db = getFirestore();
      const personalizationRef = db.doc(`users/${uid}/personalization/current`);
      await db.runTransaction(async (transaction) => {
        const requestSnapshot = await transaction.get(change.after.ref);
        if (!requestSnapshot.exists) throw new Error("Brew request was deleted during processing");
        const request = requestSnapshot.data()!;
        if (request.status !== "completed") throw new Error("Brew request is no longer completed");
        if (request.personalizationProcessedAt != null || request.processedAt != null) return;
        if (request.quickRating !== "up" && request.quickRating !== "down") {
          throw new Error("Completed brew request has invalid quickRating");
        }

        const personalizationSnapshot = await transaction.get(personalizationRef);
        const updated = updatePersonalization(
          personalizationSnapshot.exists ? personalizationSnapshot.data() : undefined,
          request.predictedTaste,
          request.detailedTaste,
          request.quickRating,
        );
        transaction.set(personalizationRef, {
          ...updated,
          lastUpdatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(change.after.ref, {
          processedAt: FieldValue.serverTimestamp(),
          personalizationProcessedAt: FieldValue.serverTimestamp(),
        });
      });
      logger.info("Processed brew feedback personalization", {uid, requestId});
    } catch (error) {
      logger.error("Failed to process brew feedback", {
        uid,
        requestId,
        error: error instanceof Error ? error.message : String(error),
        stack: error instanceof Error ? error.stack : undefined,
      });
      throw error;
    }
  },
);

export const scheduledGlobalRetraining = onSchedule(
  {
    schedule: "every day 03:00",
    timeZone: "UTC",
    region: REGION,
    timeoutSeconds: 540,
    memory: "1GiB",
    retryCount: 1,
  },
  async () => {
    try {
      await retrainGlobalModel(getFirestore());
    } catch (error) {
      logger.error("Scheduled global retraining failed", {
        error: error instanceof Error ? error.message : String(error),
        stack: error instanceof Error ? error.stack : undefined,
      });
      throw error;
    }
  },
);

export const retrainGlobalModelAdmin = onCall(
  {
    region: REGION,
    timeoutSeconds: 540,
    memory: "1GiB",
  },
  async (request) => {
    if (!request.auth || request.auth.token.admin !== true) {
      throw new HttpsError("permission-denied", "An admin custom claim is required.");
    }
    try {
      return await retrainGlobalModel(getFirestore());
    } catch (error) {
      logger.error("Manual global retraining failed", {
        callerUid: request.auth.uid,
        error: error instanceof Error ? error.message : String(error),
        stack: error instanceof Error ? error.stack : undefined,
      });
      throw new HttpsError("internal", "Global model retraining failed.");
    }
  },
);

export const deleteUserAccount = onCall(
  {region: REGION, timeoutSeconds: 120},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Authentication is required.");
    }

    const uid = request.auth.uid;
    const db = getFirestore();
    await db.recursiveDelete(db.collection("users").doc(uid));
    await getAuth().deleteUser(uid);
    logger.info("Deleted user account and associated data", {uid});
    return {deleted: true};
  },
);
