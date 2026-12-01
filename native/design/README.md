# ParkinKind native design system — Velvet Sunrise

The approved direction is Velvet Sunrise across Home/Track, History, Insights, Visits, Settings, and secondary forms. Keep the established double-arch mark, four-destination navigation, warm pale page, rose-plum accents, calm gradients, and accessible action hierarchy. Do not reintroduce the older teal/blue hybrid palette or Liquid Glass styling. Reference boards and actual captures remain archived under `docs/screenshots/native-simulator/`.

`PDDesignSystem.swift` holds the app's adaptive color tokens, spacing and minimum target dimensions, scalable double-arch mark, native landscape paths, and reusable symptom card. `bridge-mark.svg` is the source vector for the matching raster icons. Run `python3 native/design/generate_brand_assets.py` from the repository root to regenerate icon and launch assets. The generator uses Pillow at asset-generation time and no network service.

| Semantic token | Light value | Dark value | Use |
| --- | --- | --- | --- |
| Page | `#FBF5F4` | `#211923` | Main background |
| Surface | `#FFFFFF` | `#302331` | Cards, sheets, and fields |
| Ink | `#342535` | `#FAF2F5` | Body text and headings |
| Teal | `#492641` | `#F0BDCF` | Brand accent and text on surfaces |
| Action fill | `#492641` | `#492641` | Primary action background |
| On action | `#FFFFFF` | `#FFFFFF` | Text/icons on primary actions |
| Jade | `#78405E` | `#E3A6A0` | Secondary arch and chart accent |
| Sage | `#F5DFE7` | `#483247` | Soft cards and selected navigation |
| Navy | `#492641` | `#F0BDCF` | Report and analytics text |
| Blue / chart selection | `#78405E` | `#E3A6A0` | Data marks and selected period |
| Danger | `#92342B` | `#FF8576` | Destructive state |

Contrast recalculated from the current tokens: Ink on Page **13.32:1** light / **15.54:1** dark; Teal on Sage **10.14:1** / **7.07:1**; white on Action fill **12.83:1** in both appearances. Jade on Surface is **7.80:1** light / **7.25:1** dark. These are token-pair calculations; inspect actual rendered controls after system appearance, accessibility-size, and device changes.

The design favors at least 64-point primary actions and 44-point minimum interaction targets. At accessibility Dynamic Type sizes the card grid and navigation reflow vertically. Reduce Motion removes decorative transitions. Charts show local saved-entry counts and are accompanied by text equivalents; missing diary entries are never presented as symptom-free days. User-entered symptom categories, mood/sleep details, medication schedule labels, and dose-status records remain local diary content and must follow the same encrypted-storage and privacy treatment as other observations.
