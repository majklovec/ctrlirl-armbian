# [2.0.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.15.0...v2.0.0) (2026-12-06)


### Features

* **firstlogin:**  trim console setup flow ([51ef90c](https://github.com/majklovec/ctrlirl-armbian/commit/51ef90cc4ca9a3c401e96bfd39873087554ca0e4))


### BREAKING CHANGES

* **firstlogin:** first login no longer creates a regular user or applies
locale/timezone on the console; use the web setup wizard instead.

# [1.15.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.14.0...v1.15.0) (2026-12-05)


### Features

* **ssh:** move root SSH and firstboot setup to image build time ([66e4875](https://github.com/majklovec/ctrlirl-armbian/commit/66e4875dc611df1c98ad31f7e53b9f72fb71a737))

# [1.14.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.13.0...v1.14.0) (2026-12-05)


### Features

* **firstlogin:** persist chosen language to /root/.language ([15ff3c5](https://github.com/majklovec/ctrlirl-armbian/commit/15ff3c5b7ae8f2fdf24f45f04f0b749bf53b2fa4))

# [1.13.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.12.0...v1.13.0) (2026-12-05)


### Features

* **firstlogin:** skip locale generation for English (C.UTF-8) ([197f313](https://github.com/majklovec/ctrlirl-armbian/commit/197f31385be76fb68c86a9670373bd59eb4cb5d5))

# [1.12.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.11.0...v1.12.0) (2026-12-05)


### Features

* **firstlogin:** add interactive rtui_select and language sort order ([ebffafc](https://github.com/majklovec/ctrlirl-armbian/commit/ebffafc412d865a96424aef5a758e0016b84c11b))

# [1.11.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.10.0...v1.11.0) (2026-12-04)


### Features

* **firstlogin:** geolocate before prompts ([0c1e918](https://github.com/majklovec/ctrlirl-armbian/commit/0c1e9183e4135ef7211d7e99d3e518a38f93856e))

# [1.10.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.9.1...v1.10.0) (2026-12-04)


### Features

* **image:** reload udev and restart ctrlirl ([89f1fa0](https://github.com/majklovec/ctrlirl-armbian/commit/89f1fa051bb8cbd98459be0efdbd300d17d74920))

## [1.9.1](https://github.com/majklovec/ctrlirl-armbian/compare/v1.9.0...v1.9.1) (2026-12-04)


### Bug Fixes

* **image:** simplify udev capture rules ([0213710](https://github.com/majklovec/ctrlirl-armbian/commit/0213710dfb21d9fb1def2559218bf22deeac43d0))

# [1.9.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.8.0...v1.9.0) (2026-12-04)


### Features

* **image:** upgrade packages on first login ([e1ce741](https://github.com/majklovec/ctrlirl-armbian/commit/e1ce7413d4b77b4ae359b497bb50a145219f7c8a))

# [1.8.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.7.0...v1.8.0) (2026-12-02)


### Bug Fixes

* **image:** install full dnsmasq ([8d7aa65](https://github.com/majklovec/ctrlirl-armbian/commit/8d7aa65dd8f798a3bd4c8baba9b3a8720803bf55))


### Features

* **image:** add eth0 netplan and nftables nat ([731bb0a](https://github.com/majklovec/ctrlirl-armbian/commit/731bb0a535bc4edfdd16f4fb9504f4b9559ef312))

# [1.7.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.6.3...v1.7.0) (2026-12-02)


### Features

* **image:** localize first-login and reload udev ([7222594](https://github.com/majklovec/ctrlirl-armbian/commit/72225940967a7ed15c83449abbfb6cef9a9aa29b))

## [1.6.3](https://github.com/majklovec/ctrlirl-armbian/compare/v1.6.2...v1.6.3) (2026-12-02)


### Bug Fixes

* **service:** drop explicit config path ([c8fc1ed](https://github.com/majklovec/ctrlirl-armbian/commit/c8fc1eddff94ccbffe7c9449c1d5ef168b58ab20))

## [1.6.2](https://github.com/majklovec/ctrlirl-armbian/compare/v1.6.1...v1.6.2) (2026-12-02)


### Bug Fixes

* **image:** disable first-run wizard ([2f184f9](https://github.com/majklovec/ctrlirl-armbian/commit/2f184f9798515056f76cc07201d5f57c38fe39e2))

## [1.6.1](https://github.com/majklovec/ctrlirl-armbian/compare/v1.6.0...v1.6.1) (2026-12-01)


### Bug Fixes

* **status:** optimize ([2df2c00](https://github.com/majklovec/ctrlirl-armbian/commit/2df2c00ef96a88b97ce9740f5257fbcdb732a186))

# [1.6.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.5.0...v1.6.0) (2026-12-01)


### Features

* **image:** pin CERALIVE media stack ([6784f02](https://github.com/majklovec/ctrlirl-armbian/commit/6784f024011399dc299cbc0de4c2a803ac998dac))

# [1.5.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.4.1...v1.5.0) (2026-12-01)


### Features

* **image:** replace belaUI audio rules ([cf807df](https://github.com/majklovec/ctrlirl-armbian/commit/cf807dfa76b05f2f31efee47c0a16e7e76060c5a))

## [1.4.1](https://github.com/majklovec/ctrlirl-armbian/compare/v1.4.0...v1.4.1) (2026-12-01)


### Bug Fixes

* **image:** use absolute ctrlirl config path ([d5cd30c](https://github.com/majklovec/ctrlirl-armbian/commit/d5cd30cca7f36d8be06edbfa1283663121165596))

# [1.4.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.3.0...v1.4.0) (2026-11-29)


### Features

* **image:** lock root shell after user creation ([fdb2420](https://github.com/majklovec/ctrlirl-armbian/commit/fdb24205dfad8af92ddf59431a1e16a68ff5b926))

# [1.3.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.2.0...v1.3.0) (2026-11-28)


### Features

* **image:** add firstlogin automation ([5e26cb0](https://github.com/majklovec/ctrlirl-armbian/commit/5e26cb03a9f74e8f200b2c1512e14c34d30cb776))

# [1.2.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.1.0...v1.2.0) (2026-11-28)


### Features

* **image:** configure WLAN AP, NAT and services ([ea33133](https://github.com/majklovec/ctrlirl-armbian/commit/ea33133caf411415cab925f1501b32731c4c286f))

# [1.1.0](https://github.com/majklovec/ctrlirl-armbian/compare/v1.0.2...v1.1.0) (2026-11-28)


### Bug Fixes

* **build:** use correct ctrlirl-coder apt keyring ([a6eb933](https://github.com/majklovec/ctrlirl-armbian/commit/a6eb933623b78c12c131a65bc8a99701995bb7fe))


### Features

* **build:** install ctrlirl via apt ([aa3782f](https://github.com/majklovec/ctrlirl-armbian/commit/aa3782f06db3a6327929a30bc03613135a910fef))
* **image:** configure WLAN AP with NAT ([dc41239](https://github.com/majklovec/ctrlirl-armbian/commit/dc41239260aa455fd6a2fe14fae1772473f16656))

## [1.0.2](https://github.com/majklovec/ctrlirl-armbian/compare/v1.0.1...v1.0.2) (2026-11-27)


### Bug Fixes

* **release:** set version output via GITHUB_OUTPUT and detect publish by tag ([a7cffce](https://github.com/majklovec/ctrlirl-armbian/commit/a7cffce6f8ad942b18f88c4e31dd8a41deb98b93))

## [1.0.1](https://github.com/majklovec/ctrlirl-armbian/compare/v1.0.0...v1.0.1) (2026-11-27)


### Bug Fixes

* **release:** gate image upload on release publish, not version diff ([8131a89](https://github.com/majklovec/ctrlirl-armbian/commit/8131a89c22ea86dbb023fcd0c34b0ec46f1db1b6))

# 1.0.0 (2026-11-27)


### Bug Fixes

* **readme:** test release ([49781b4](https://github.com/majklovec/ctrlirl-armbian/commit/49781b46c09ae3cf4f7bed6f4bfa3aa16b9a472c))
* **release:** test ([1526b40](https://github.com/majklovec/ctrlirl-armbian/commit/1526b400059e0d65e3d6a66e6fadbf798ee186ec))
