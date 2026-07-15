# Coffee Recipe Reference Literature

A literature survey supporting the project's goal of predicting optimal brewing recipes (grind amount, water temperature, brew time) from coffee bean characteristics and user taste preferences (see `.github/copilot-instructions.md` for the project's data model and regression approach).

Papers are grouped into three themes:

- **A. Brewing parameter ↔ sensory/chemical correlation** — how grind size, temperature, ratio, and time affect extraction, TDS, and taste
- **B. AI / ML models for coffee brewing & quality** — prior computational approaches to recommending or optimizing recipes
- **C. Bean & roast flavor chemistry** — how origin and roast level shape the flavor attributes a recipe engine must target

Where the publisher allowed automated download, the PDF was saved to `reference/papers/`. Several publishers (Elsevier/ScienceDirect, MDPI, Nature/PMC, PeerJ) block automated/datacenter downloads with bot-detection challenges; for those, only full bibliographic info and the DOI/link are listed below, per project owner's instruction.

## A. Brewing parameter ↔ sensory/chemical correlation

### 1. Wang & Lim (2023)
Wang, X., & Lim, L.-T. (2023). Effects of grind size, temperature, and brewing ratio on immersion cold brewed and French press hot brewed coffees. *Applied Food Research*, 3(2), 100334. https://doi.org/10.1016/j.afres.2023.100334
- Studied grind size (282–1057 µm), water temp (4–37 °C), and brew ratio (1:3–1:11) crossed with hot vs. cold immersion brewing.
- Finer grind and higher temperature both increase extraction yield/rate; higher brew ratio increases yield and titratable acidity but not extraction rate.
- TDS correlates strongly with phenol/caffeine content, acidity, and color — useful as a proxy target variable.
- PDF: not downloadable (ScienceDirect blocks automated access); see DOI above.

### 2. Morresi et al. (2020)
Morresi, A. M., Truglio, K., Specchio, J., & Kerrihard, A. L. (2020). Effects of grind size and brew time upon sensory traits, consumer likability and antioxidant activity of Arabica cold brew. *International Journal of Food Science & Technology*, 56(4). https://doi.org/10.1111/ijfs.14824
- Tested 3 grind sizes (0.65/1.15/1.65 mm) × 3 immersion times (18/24/30 h) at 4 °C.
- Grind size had little effect on sensory/hedonic scores despite affecting antioxidant activity — extraction time and grind don't map linearly onto liking.
- Non-monotonic result: 24 h scored lowest, 18 h and 30 h scored higher — a caution against assuming monotonic brewing-variable → preference relationships.
- PDF: not downloadable (Oxford Academic blocks automated access); see DOI above.

### 3. Fuller & Rao (2017)
Fuller, M., & Rao, N. Z. (2017). The effect of time, roasting temperature, and grind size on caffeine and chlorogenic acid concentrations in cold brew coffee. *Scientific Reports*, 7, 17979. https://doi.org/10.1038/s41598-017-18247-4
- Medium roast yields higher caffeine and 3-chlorogenic acid (3-CGA) than dark roast in cold brew; grind size (medium vs. coarse) had no significant effect.
- Caffeine/3-CGA reach equilibrium in 6–7 h, much faster than the 10–24 h commonly used — relevant if brew time is ever a controllable output variable.
- Perceived acidity differences between hot/cold brew are likely not explained by caffeine or 3-CGA alone.
- PDF: not downloadable (Nature/PMC use a JS bot-detection challenge); openly licensed CC-BY 4.0 — see DOI above.

### 4. Cameron et al. (2020) — PDF saved
Cameron, M. I., Morisco, D., Hofstetter, D., Uman, E., Wilkinson, J., Kennedy, Z. C., Fontenot, S. A., Lee, W. T., Hendon, C. H., & Foster, J. M. (2020). Systematically improving espresso: Insights from mathematical modeling and experiment. *Matter*, 2(3), 631–648. https://doi.org/10.1016/j.matt.2019.12.019
- Builds a mechanistic extraction model (mass transport + solubility) validated against real café espresso shots, linking grind/dose/pressure to extraction yield and shot-to-shot variability.
- Demonstrates that a big share of "bad shots" comes from uneven flow/channeling, not just wrong average grind/dose — a mechanistic complement to the project's data-driven regression.
- PDF: `reference/papers/Cameron_2020_Systematically_Improving_Espresso.pdf` (accepted author manuscript, via OSTI.gov).

### 5. Lee, Smith & Arshad (2023) — PDF saved
Lee, W. T., Smith, A., & Arshad, A. (2023). Uneven extraction in coffee brewing. *Physics of Fluids*, 35(5). https://doi.org/10.1063/5.0138998 (preprint: arXiv:2206.12373)
- Explains the counter-intuitive finding that grinding *too* finely can *decrease* extraction: a two-pathway flow model shows fine grinds create uneven porosity/permeability, causing one pathway to dominate flow and over-extract while the other under-extracts.
- Implies grind size has a non-monotonic relationship with extraction yield — important if grind/dose is ever added as a controllable output in this project's model.
- PDF: `reference/papers/Lee_Smith_Arshad_2022_Uneven_Extraction_Coffee_Brewing.pdf` (arXiv preprint version).

### 6. Genovese, Caporaso & Baiano (2025)
Genovese, A., Caporaso, N., & Baiano, A. (2025). The impact of brewing methods on the quality of a cup of coffee. *Beverages*, 11(5), 125. https://doi.org/10.3390/beverages11050125
- Review comparing espresso, filter, French press, and cold brew: brewing method, water quality, temperature, and ratio all significantly affect aroma, TDS, acidity, body, and crema stability.
- Useful as a survey of which brewing variables matter most per brew method, if the project expands beyond a single brew method.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

### 7. Sijko-Szpańska, Mystkowska & Dmitrowicz (2025)
Sijko-Szpańska, M., Mystkowska, I., & Dmitrowicz, A. (2025). Influence of brewing methods on the bioactive and mineral composition of coffee beverages. *Molecules*, 30(20), 4080. https://doi.org/10.3390/molecules30204080
- Compares espresso, V60, French press, and simple infusion across grind/ratio/time; brewing method and coffee species significantly affect caffeine, polyphenol, and mineral content.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

## B. AI / ML models for coffee brewing & quality

### 8. Bramantoro et al. (2025)
Bramantoro, A., Maskur A, M. R., Alzahrani, A. A., Jeffery, Z., & Shiddiqi, A. M. (2025). Optimization of pour-over coffee extraction variables using reinforcement learning. *PeerJ Computer Science*, 11, e3219. https://doi.org/10.7717/peerj-cs.3219
- Directly relevant precedent: optimizes roast level, grind size, brew ratio, extraction time, water temperature, and TDS using an RL agent, benchmarked against KNN, decision tree, and SVM.
- RL achieved the best accuracy (90.0%) vs. KNN (88.3%) and much better than decision tree/SVM — evidence that this project's linear-regression recipe engine could likely be improved by a learned/RL policy as more feedback data accumulates.
- PDF: not downloadable (PeerJ blocks automated access, HTTP 403 on direct PDF); full text HTML freely readable at the DOI above.

### 9. de Berardinis et al. (2020) — PDF saved
de Berardinis, J., Pizzuto, G., Lanza, F., Chella, A., Meira, J., & Cangelosi, A. (2020). At your service: Coffee beans recommendation from a robot assistant. arXiv:2008.13585.
- Predicts subjective coffee bean qualities from objective bean features using supervised learning, then clusters beans in the subjective-feature space with unsupervised learning; reports up to 92.7% recommendation accuracy on a real reviews dataset.
- Directly analogous architecture to this project's "predict brewing/recipe suitability from bean specs + preferences" problem, but for bean *selection* rather than brewing *conditions*.
- PDF: `reference/papers/deBerardinis_2020_Coffee_Beans_Recommendation_Robot_Assistant.pdf` (arXiv preprint).

### 10. Melewwe Thantrige (2023) — Master's thesis
Melewwe Thantrige, M. K. (2023). *Utilizing Machine Learning Techniques for Excellent Coffee Prediction* [Master's thesis, National College of Ireland]. https://norma.ncirl.ie/7570/
- Compares Random Forest, Gradient Boosting, SVR, and a hybrid ensemble for predicting coffee quality from sensory + non-sensory attributes; SVR generalized best (lowest RMSE/MAE, highest R²).
- Grey literature (unpublished thesis, not peer-reviewed) — included because it directly benchmarks regression model families against each other for a coffee-quality prediction task similar to this project's.
- PDF: not downloadable via automated request (login-gated document actions on repository); abstract and metadata are public at the URL above.

### 11. Nettesheim, Burggräf & Steinberg (2024)
Nettesheim, P., Burggräf, P., & Steinberg, F. (2024). Applications of machine learning in the brewing process: a systematic review. *Discover Artificial Intelligence*, 4(1), 21. https://doi.org/10.1007/s44163-024-00177-6
- Systematic review of ML applications across (beer/coffee-adjacent) brewing processes — useful as a map of applicable ML technique families (regression, classification, RL, deep learning) and where each has been used for process control vs. quality prediction.
- PDF: not downloadable (Springer blocks automated access, HTTP 406); see DOI above.

### 12. Choi et al. (2024)
Choi, J., Lee, S., Kang, K., & Suh, H. (2024). Lightweight machine learning method for real-time espresso analysis. *Electronics*, 13(4), 800. https://doi.org/10.3390/electronics13040800
- Uses computer vision + lightweight clustering/ML on crema appearance for real-time brewing feedback/control, aimed at low-compute (on-device) deployment.
- Relevant precedent for this project's plan to run inference in pure Dart on-device rather than a heavy server-side model.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

### 13. Rocha et al. (2024)
Rocha, R. A. R., da Cruz, M. A. D., Silva, L. C. F., Costa, G. X. R., Amaral, L. R., Bertarini, P. L. L., Gomes, M. S., & Santos, L. D. (2024). Evaluation of Arabica coffee fermentation using machine learning. *Foods*, 13(3), 454. https://doi.org/10.3390/foods13030454
- Uses ML to link post-harvest fermentation/processing conditions to chemical markers and sensory scores; identifies which chemical markers are most predictive of final sensory outcome.
- Relevant if the project extends its data model upstream to post-harvest processing, not just brewing conditions.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

## C. Bean & roast flavor chemistry

### 14. Obando & Figueroa (2024)
Obando, A. M., & Figueroa, J. G. (2024). Effect of roasting level on the development of key aroma-active compounds in coffee. *Molecules*, 29(19), 4723. https://doi.org/10.3390/molecules29194723
- Identifies 74 volatile compounds (25 aroma-critical) across roast levels; light/very-light roasts share similar aromatic profiles, dark roasts shift toward burnt/sulfurous notes.
- Useful if bean roast level is added as an input feature, since it non-linearly shifts the achievable flavor space.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

### 15. Dippong et al. (2022)
Dippong, T., Dan, M., Kovacs, M. H., Kovacs, E. D., Levei, E. A., & Cadar, O. (2022). Analysis of volatile compounds, composition, and thermal behavior of coffee beans according to variety and roasting intensity. *Foods*, 11(19), 3146. https://doi.org/10.3390/foods11193146
- Characterizes how bean variety (Arabica/Robusta) and roasting intensity change chemical composition and volatile/thermal profiles.
- Supports the "coffee bean variable" side of the project's data model (grinding level, bean specification) with underlying chemistry.
- PDF: not downloadable (MDPI blocks datacenter/automated access); see DOI above.

### 16. Belgis et al. (2025) — PDF saved
Belgis, M., Azizah, A. N., Afandi, F. A., Taruna, I., Witono, Y., & Susanti, S. (2025). Effect of origin, temperature, and roasting time on the volatile compounds of Arabica coffee (*Coffea arabica*): A meta-analysis study. *Philippine Journal of Science*, 154(6a), December 2025.
- Meta-analysis reconciling conflicting findings across studies on how geographic origin and roast temperature/time interact to shape volatile compound profiles (e.g., pyrazines, furfural).
- Relevant to incorporating bean origin as a predictive feature, since origin measurably shifts the volatile/flavor fingerprint independent of roast.
- PDF: `reference/papers/Origin_Temp_RoastingTime_Volatiles_Arabica_MetaAnalysis_2025.pdf`.

## Takeaways for this project

- The original project's multivariate **linear** regression (5 taste inputs → 3 brewing outputs) is a reasonable baseline, but #8 (RL outperforming KNN/decision tree/SVM) and #10 (SVR outperforming Random Forest/GBM) both suggest non-linear models tend to generalize better once more feedback data is collected.
- Several papers (#1, #2, #5) show brewing-variable → outcome relationships are **non-monotonic** (e.g., grind size vs. extraction, brew time vs. sensory liking) — a plain linear model may not capture these; consider polynomial features or a small neural net/regression-tree ensemble as the dataset grows.
- Bean-side variables not currently in the project's model — roast level (#3, #14), variety (#15), and origin (#16) — are documented to materially shift the achievable flavor space and could improve prediction accuracy if added as input features.
- #9 and #12 are the closest architectural precedents (ML recommendation from bean/brewing features; lightweight/on-device inference), and directly support the plan (documented in `.github/copilot-instructions.md`) to implement inference in pure Dart on-device.
