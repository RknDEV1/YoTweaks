# Third-Party Notices

Facet incorporates ideas, protocols, or code adapted from the following open-source projects:

- **hotd0g** — Copyright (C) 2026 Simon Münch (`lostfnm`), licensed under **GPL-3.0**.
  - https://github.com/lostfnm/hotd0g
- **blobswap** — `roooot` / `ruter`, carrier-bookmark FileProvider identifier forging, licensed under **GPL-3.0**.
  - https://github.com/rooootdev/blobswap
- **NeoSpring** — `rooootdev`, `neonmodder123`, `skadz108`, adapted via GestaltX, licensed under **GPL-3.0**.
  - https://github.com/rooootdev/neospring
- **AirBeep** — `LinkPass888`, call recording tone paths, silent audio assets, and hotd0g shim structure.
  - https://github.com/LinkPass888/AirBeep
- **Nugget / GoldenNugget** — `leminlimez` / `GoldensHQ`, status bar override structure and preference key references.
  - https://github.com/leminlimez/Nugget

## ZIPFoundation

[ZIPFoundation](https://github.com/weichsel/ZIPFoundation) is used to read keypad theme archives.

MIT License

Copyright (c) 2017-2026 Thomas Zoechling (https://www.peakstep.com)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.


## 3105 / 3106 patch package compatibility

The patch-package model and codec in `Sources/Core/PatchProjectModels.swift` and `Sources/Core/PatchPackageCodec.swift` are adapted from QuinnTangO/3106:

- Repository: https://github.com/QuinnTangO/3106
- Source files: `ThreeOneOSSix/helpers/PatchProjectModels.swift` and `ThreeOneOSSix/helpers/PatchPackageCodec.swift`
- License: GNU General Public License, version 3 (GPL-3.0)

The package magic, AES-GCM envelope, PBKDF2 derivation, and key-fingerprint behavior are retained. The codec in the referenced 3106 revision accepts schemas v1–v3; it reads/writes `.3105` and `.3106` files that use this shared `3105PATCH` envelope and preserves the filename extension. Later 3106 schemas are not claimed as compatible until verified and implemented.

The `.3105` compatibility behavior was cross-checked against YangJiiii/3105:

- Repository: https://github.com/YangJiiii/3105
- Patch guide: https://github.com/YangJiiii/3105/blob/main/docs/PATCH_GUIDE.md
- License: GNU General Public License, version 3 (GPL-3.0)

The container discovery, App Group validation, file operations, Hotd0g adapter, transaction journal, backup snapshots, and SwiftUI interface are YoTweaks-specific adaptations. They use the existing `Hotd0g` bridge instead of importing 3106's separate sandbox-grant/exploit backend. App Groups are accepted only when a UUID container under `Containers/Shared/AppGroup` has metadata identifying it with a `group.` identifier.
