# UTM auxiliary localization smoke benchmark

Ten original JPEGs from the **test** split of [UTM Dataset](https://huggingface.co/datasets/claytonsds/UTM_Dataset), owner ClaytonSdS / C. S. Santos and M. N. Arima, were downloaded on 30 November 2026 from repository revision `99460491c573bdaaedf4bec328ea4c7bc45eca95`. The dataset card describes U-tube manometers and centimeter level labels. It gives **CC BY-SA 4.0** terms; credit and ShareAlike apply to redistributed images and derivative overlays. Original path, source URL, label, split, size, license, and SHA-256 are in `source-manifest.csv`. Only 10 small files were fetched, not the 1.3 GB dataset. Do not remove attribution if sharing this subset.

This is an **auxiliary domain**. The test images show a narrow liquid column beside a tape, not water in the owner's transparent glass or a river staff gauge. The card does not provide per-image pixel waterline coordinates or a calibration datum/geometric transform compatible with the RekanVision container estimator. The existing row-profile detector is run on manually selected tube-interior ROIs only. Labels are retained as source metadata and **never used to place the ROI or pick a line**. No centimeter prediction, MAE, or RMSE is produced. The 10 chosen labels were a bounded smoke sample, not a representative random sample; several photos are visually similar. The overlays permit manual inspection but are not independent pixel ground truth.

Run from `D:\Rekan Siaga\rekanvision-poc`:

```powershell
.\.venv\Scripts\python.exe .\benchmark_localization.py --manifest '..\rekansiaga-web\datasets\rekanvision\external-benchmark\source-manifest.csv' --output '..\rekansiaga-web\datasets\rekanvision\external-benchmark\derived\benchmark.json' --overlay-dir '..\rekansiaga-web\datasets\rekanvision\external-benchmark\derived\overlays'
```

The script verifies source-image hashes, reports pixel candidate and quality for every sample, and never returns a centimeter estimate. Its outputs remain local `TEST` and cannot create alerts.
