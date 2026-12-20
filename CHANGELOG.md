# Changelog

## v2.1.5 (2026-12-20)

**Bug Fixes**

- **routing** Keep routes visible and connected while testing alternatives, reuse recent AI latency measurements, and retire return-to-China routing. (5f461b0)
- **routing** Keep the route screen stable when leaving a profile. (b3b78cf)
- **routing** Keep existing connections open when routes change. In smart mode, Netflix and YouTube follow general selection, mainland rules use the configured direct route, and only automatic AI selection excludes Hong Kong. (9a16ddd)

## v2.1.4 (2026-12-08)

**Bug Fixes**

- **network** Keep login and subscription requests working when encrypted DNS is unavailable and the system can resolve a verified Cloudflare address. (f14ca05)

## v2.1.3 (2026-12-08)

**Features**

- **zolnit** Drag and release the glass selectors for connection mode and AI routing. The Connect button lights under your touch and springs back. (91bf2fd)

**Bug Fixes**

- **zolnit** Keep the Connect button centered during a horizontal or vertical drag. (903447b)
- **routing** Choose an AI route after checking its actual exit region. Automatic selection excludes Hong Kong exits. (4d7d077)
- **routing** Recheck AI routes after a network change and simplify the All Routes screen. (f8be3ee)
- **startup** Open the app with a valid signed session and refresh account data in the background. (0257703)

## v2.1.2 (2026-12-08)

**Bug Fixes**

- **release** Ship the simplified All Routes controls, AI mode switcher, and stable Connect button from the 2.1.1 candidate. Resume macOS notarization after a build retry when the prior attempt never started signing. (686e59a)

## v2.1.1 (2026-12-08)

**Bug Fixes**

- **routing** Preserve the existing automatic routing rules for services other than AI. (1dac3a2)
- **ui** Keep the Connect button in place when the timer appears and make its states easier to distinguish in dark mode. (f598601)
- **routing** Switch AI routing between automatic, manual, and direct, with a clear prompt when no qualified automatic route exists. (eda1f8f)
- **ui** Simplify All Routes, put speed testing beside the route list, and move failed routes into the filter menu. (2dce918)

## v2.1.0 (2026-12-07)

**Features**

- **ui** Animate the Connect and sign-in backgrounds with three drifting colors that blend and gently repel. (cb68871)
- **zolnit** Keep sign-in and subscription refresh available when Cloudflare endpoints cannot be reached. (c3242ca)
- **httpdns** Authenticate and enroll devices without the CDN (6884200)
- **zolnit** Refresh the login screen and use native signup, password recovery, feedback surveys and verified installer downloads (21c3087)
- **ui** The Connect button turns green when the VPN is connected and returns to blue after disconnecting. (c9dbdf4)

**Bug Fixes**

- **network** Keep verification codes, rewards and Apple billing available when the app switches to the HTTPS fallback. (c6660c6)
- **release** Pass the configured HTTPDNS bootstrap to release builds (e779c7e)
- **build** Forward iOS build logs without splitting UTF-8 (6f60d24)
- **zolnit** Open About natively and keep website links external (f5d6c3c)
- **build** Sync generated Riverpod action provider (c8072e2)
- **zolnit** Give signup and recovery users specific guidance when an email alias or verification code is rejected (43f6728)
- **network** Prefer recently successful official HTTPS addresses on the current network (0e6d950)
- **ios** Fix in-app VPN connections on iOS when owned DNS and bundle routing are enabled. (6246fd3)
- **ios** Keep the latest VPN route when restarting from iOS Control Center or a widget. (d48fe35)
- **routing** Restore automatic AI routing after manual selection when the current subscription still qualifies. (6e6eb30)
- **routing** Switch back to automatic after choosing a route manually on the All Routes screen. (3641bac)
- **ui** Fix broken corners and dark edge artifacts on the Connect and Account cards. (97dab04)
- **network** Fall back to another address when a login or subscription server accepts TCP but fails TLS. (efa3509)
- **ui** Refine the lighting and glass across the four main screens, and give the account overview separate management and renewal pages. (27500b5)
- **ui** Rework the Connect, Routes, Plans, and Account screens with clearer glass, animated lighting, and a phone landscape layout. (06a8da6)
- **ui** Keep the connection page stable on phones and put the Help & support shortcut in the header. (9dc2499)
- **ui** Improve the readability of selected regions in light mode and keep the connection page stationary when it fits. (59f522b)
- **ui** Restore Liquid Glass and background lighting after upgrading. Refine the connection, routes, plans, and account screens and correct the connection tab icon. (70d83a4)

## v2.0.0 (2026-12-03)

**Features**

- **client** Support two-factor verification during app sign-in. Passkey availability depends on website and app signing configuration. (4558f62)
- **client** Give the connection screen a clearer VPN status and quick actions. (93c5313)
- **client** Redesign navigation and controls with an adaptive Liquid Glass layout for phones, tablets, and desktops. (820ab4a)
- **client** Add in-app support, hide failed routes, and retry unavailable plan quotes. (ac866ec)

**Bug Fixes**

- **core** Select owned HTTPS endpoints after verified TLS (f38159e)
- **client** Keep home actions reachable on short displays (7b80c6b)
- **client** Restore reachable servers to the routes list (fd2f6ac)
- Discover nested plugin tests (945a0fd)
- Defer page polling until after activation frame (0a18978)
- **client** Stop support handoff when the app session is rejected (61b86db)
- **client** Restore quick VPN controls and keep selected routes working across nested routing groups. (8ba8e17)

**Performance**

- **core** Reuse secure connections for DNS lookups to the ZolNit service. (67edc6b)

## v1.1.26 (2026-11-29)

**Features**

- **client** Add VPN connection and latency diagnostics, app usage statistics, and signed-in support from the app. Show feedback prompts for eligible accounts. When enabled, sampled Android and iOS replays show only the connection controls. Manage diagnostics in Settings. (3ad58dc)

## v1.1.25 (2026-11-29)

**Features**

- **client** Add connection and latency diagnostics with an account settings control. Open the signed-in ZolNit help desk from the app and offer feedback when an eligible account reaches a subscription milestone. (e5256e1)

**Bug Fixes**

- **client** Limit mobile session replay to the connection controls after a connection attempt. (da1dc37)

## v1.1.24 (2026-11-28)

**Bug Fixes**

- **client** Improve Windows Core cleanup and Android VPN restart handling; refresh routing caches after configuration changes. Make backups and rule-set updates more reliable, protect build outputs on replacement failure, and prevent stale editor suggestions. Improve accessibility for node selection, password fields, error messages, invitations, and Android widgets. (bdc7863)

## v1.1.23 (2026-11-27)

**Bug Fixes**

- **ios** Start the VPN from Control Center or a widget after a restart expires, even while ZolNit is suspended. (449bc8d)
- **client** Restore desktop proxy settings after a failed connection. Retry support tickets in place and open the requested in-app link. Reduce repeated work in DNS lookups, inbox sync, connection history, and tray updates. (ba92c3f)

## v1.1.22 (2026-11-27)

**Bug Fixes**

- **connection** Honor the latest quick control action while Android or iOS restarts the VPN. (82356ea)
- **android** Keep an accepted VPN restart running when Android closes the app interface. (07f2a4f)
- **network** Restore desktop proxy settings after a failed connection or Core exit. On mobile, a newer stop request takes precedence over a restart. (fe1f3ef)
- **support** Retry a support ticket that failed to load without leaving the page. (402f20b)
- **account** Recover sign-in after registration and open the requested page when two in-app web links are selected. (e25bd86)
- **macos** Explain when the virtual network adapter requires an installed app and verify system proxy settings across network services. (718338b)

**Performance**

- **tray** Update only affected menu items as latency results arrive. (212b0f0)
- **client** Reduce repeated DNS lookups, inbox writes, and copying when connection history is full. (38f1b06)

## v1.1.21 (2026-11-26)

**Bug Fixes**

- **macos** Simplify the macOS menu bar by hiding internal routing groups for ZolNit subscriptions. (b5c58ea)

## v1.1.20 (2026-11-26)

**Bug Fixes**

- **ios** Start reliably from the widget or Control Center after the app has been idle or while settings refresh. (c508017)
- **core** Use the latest valid signed subscription when restarting the VPN from a widget or Control Center. (4479187)

## v1.1.19 (2026-11-25)

**Bug Fixes**

- **ci** Restore VPN startup with signed subscriptions on iPhone and iPad and avoid false connection failures during startup. (84ee47f)

## v1.1.18 (2026-11-25)

**Bug Fixes**

- **ios** Start the iPhone or iPad VPN with your current signed subscription, including on a fresh installation. (b440ed3)
- **client** Show a connection error when VPN startup fails after subscription settings have loaded. (fd80bf4)
- **ios** Keep an iPhone or iPad connection attempt active while the previous VPN stop finishes. (4067d24)

## v1.1.17 (2026-11-25)

**Bug Fixes**

- **ios** End the wait when iOS stays disconnected after a VPN start request. (2a2404f)
- **ios** Show a connection error when the iPhone or iPad VPN fails to start. (ad2d31e)

## v1.1.16 (2026-11-24)

**Features**

- **routing** Use known Android and desktop apps as an additional signal in smart routing (844a053)

## v1.1.15 (2026-11-24)

**Bug Fixes**

- **routing** Update the automatic service route as soon as it is selected and simplify manual routing controls (67a8148)

## v1.1.14 (2026-11-24)

**Bug Fixes**

- **ios** Help iPhone and iPad connections recover after a network change. (87092d4)
- **ios** Fix background renewal on iPhone and iPad when the signed subscription response is large. (e7c3815)

**Performance**

- **client** Connect sooner when one IP address family is slow to respond, and refresh connections after switching networks. (ec52be1)
- **network** Reuse HTTPS connections for ZolNit requests when the network and sign-in session match. (93919fa)
- **client** Keep browsing responsive during line tests and measure your selected lines first. (54d60b5)

## v1.1.13 (2026-11-24)

**Bug Fixes**

- **android** Exclude device-bound app data from Android cloud backups. (50a49ed)
- **android** Open Android VPN settings when another VPN may be preventing ZolNit from connecting. (b91948d)
- **client** See the active AI route, switch modes promptly, and choose a route manually. (f11184c)
- Discard outdated route checks after switching networks and handle invalid proxy ports and Windows upgrades more reliably. (6487c69)
- Refresh cached addresses after a network change and show a message if the connection cannot start. (6feaa81)
- Keep selected apps when filtering the list and keep icons steady while they load. (d80d485)
- **dns** Use encrypted DNS for public lookups when enabled by your subscription. (adedb10)
- **client** See Free plan limits and invitation benefits, with clearer feedback when switching routes. (d97fa85)

## v1.1.12 (2026-11-22)

**Bug Fixes**

- **network** Restore configuration downloads for signed subscriptions and show a connection error when the network is unavailable. (5f7551b)

## v1.1.11 (2026-11-22)

**Features**

- **network** Encrypt the handshake hostname on supported ZolNit HTTPS connections. (a1859ba)
- **network** Use encrypted DNS and direct IP connections to ZolNit services and nodes. Android and iOS use the official HTTPDNS SDK. (49daa93)

## v1.1.10 (2026-11-15)

**Bug Fixes**

- **ios** Keep your latest VPN start or stop request when using iPhone or iPad shortcuts. (aded666)

## v1.1.9 (2026-11-14)

**Bug Fixes**

- Install iPhone and iPad updates directly from the app instead of opening the download page. (772b9f0)
- Show the device selection prompt reliably when installing an update on iPhone or iPad. (628bfe3)

## v1.1.8 (2026-11-14)

**Bug Fixes**

- Open checkout more reliably for one-time purchases, even when the VPN is off. WeChat Pay remains unavailable on mobile. (a8ebedc)

## v1.1.7 (2026-11-14)

**Bug Fixes**

- Retry if a Mac installer cannot be created on the first attempt. (b551482)
- Keep the connection screen in place when returning to the app on iPhone and iPad. (ebafce8)

## v1.1.6 (2026-11-14)

**Features**

- Use a separate browser session when opening ZolNit on your computer. (ba6e5ea)
- Open the ZolNit website from the app without signing in again. (d6a5083)

## v1.1.5 (2026-11-14)

**Features**

- Install signed and notarized Mac updates. (6e60440)

**Bug Fixes**

- Avoid unnecessary retry instructions when connection information is temporarily unavailable. (622b700)
- Show consistent connection information on the home and server pages. (ae3ebe9)
- Restore launch at login support on macOS 12. (1f67d38)
- Improve Mac installer compatibility. (b07fcf7)
- Improve the checks used to prepare Mac installers. (43cc308)
- Improve background connection refreshes on iPhone and iPad. (ae79772)
- Find iPhone and iPad updates automatically and open the correct installation page. (29fe94e)
- Avoid unnecessary VPN restart reminders after returning to the app on iPhone or iPad. (479db01)

## v1.1.4 (2026-11-08)

**Bug Fixes**

- **client** Improve connection reliability, show invitation cashback, and clear installed update alerts (66f9f5c)

## v1.1.3 (2026-11-08)

**Features**

- Find your invitation link and rewards directly from Home. (fe13ec8)

**Bug Fixes**

- Keep updates recoverable after permission denial or cancellation and keep connection settings stable. (65e46bf)

## v1.1.2 (2026-11-08)

**Bug Fixes**

- Show readable update notes with long details collapsed (f8b59c6)

## v1.1.1 (2026-11-08)

**Bug Fixes**

- Format update notes clearly and keep long details collapsed (3174744)

## v1.1.0 (2026-11-08)

**Features**

- Signed subscription protection, gift-card redemption, and more reliable updates. (ac448d2)
- Download updates in the background and apply them after restarting. (56be73e)
- Receive account and service updates automatically, with recovery after a connection interruption. (892ba4f)
- Pay inside the Android app and return easily from Preferences. (e024679)
- Sign in automatically after registration and browse one entry per server. (60cb925)
- Use the same navigation and clear connection controls on phones, tablets, and computers. (96ec813)
- Keep valid connections working through temporary service failures. (4f6f9b0)
- Verify downloaded updates before installation. (e23394e)
- Choose suitable exits for supported services with smart routing. (0d7a4a5)
- Restore your signed-in session when the app starts. (22263d1)
- Find account details, orders, and invitations in separate tabs. (4fd24ab)
- Manage server locations, account details, and preferences in the app. (49b9ad8)
- Read account, support, and invitation details more clearly. (24f74c1)
- Browse connection and plan pages with layouts suited to your screen. (86269f9)
- Sign in with the ZolNit interface and manage monthly renewal. (423fa25)
- See renewal prices before confirming, with clearer payment messages. (2a80939)
- Manage your account and subscription from ZolNit. (dcd2f52)
- Use connection tools and verified updates across supported platforms. (88476f4)
- Improve proxy connections and consistency between platforms. (0713ff7)
- Keep the experimental iOS build available for development; public iOS installation is not included. (2c8c9f8)

**Bug Fixes**

- **release** Keep release notes and download details in sync when a release is retried. (dc5a0c8)
- Wait for payment confirmation automatically and simplify order cards. (dc13158)
- Remove withdrawn notices and slide between pages without overlapping content. (97fdb41)
- Recover interrupted updates without delaying startup. (65f45fb)
- Restore automatic account updates, in-app checkout, and latency tests. (16087b9)
- Use consistent typography in the notification inbox. (2470714)
- Keep VPN connected when a background refresh temporarily fails. (7e389d6)
- Show VPN state separately from a configuration refresh error. (98deee6)
- Recover sign-in and service requests across platforms. (921db4c)
- Keep the same light and dark colors on nested pages. (967a6b9)
- Fit headers to tablets and wider phone windows. (943c403)
- Adapt connection controls and content to the window size. (24f7675)
- Use ZolNit icons and start directly in the app. (7651531)

## v0.9.1 (2026-10-17)

**Breaking Changes**

- **network** Desktop TUN keys follow the profile unless picked; changed values carry over (cb08088)

**Features**

- **l10n** French, Spanish and Korean translations (f43755c)
- **android** No more Firebase analytics or crash reporting (bc72bba)
- **network** Per-key desktop TUN settings; system proxy and tray fixes (cb08088)
- **theme** Redesigned theme colors and color styles (5eafd7a)
- **dashboard** A redesigned dashboard around the current exit (9bd258f)
- **profiles** Profile-detail resources and include-all in custom groups (0bac500)
- **proxies** Proxy groups as cards, group tabs as chips (2ea52fd)
- **views** Sortable tables for connections, requests and DNS (da6fb0a)
- **ui** Optional two-tier Liquid Glass and slide-to-pick menus (7c9627f)
- **ui** iOS-style surfaces, alerts and sheets; clearer TV focus (9bd2286)

**Bug Fixes**

- **ui** Fix pasting and Chinese input in text fields (5607f70)
- **core** Large profiles no longer crash; downloads trust core CAs (5984c16)

**Performance**

- **android** Smoother Android UI while the proxy is busy (2201c19)

## v0.9.0 (2026-10-14)

**Breaking Changes**

- **views** DNS and NTP override toggles are removed; picked keys apply to every profile (491fae1)
- **database** Custom overwrites are removed; rebuild them as custom profiles (1677024)

**Features**

- **views** Per-key DNS, NTP, sniffer and TUN settings (491fae1)
- **profiles** Custom profiles (3abda78)
- **ui** Stacked sheets, context menus and a sort mode (8c43053)
- **providers** DNS, Hosts and ports apply without a restart (532ebf0)
- **android** Launcher shortcuts and one-step on-demand access (d3fa225)
- **core** Share link import and mrs rule sets (2fa2f7f)

**Bug Fixes**

- **database** Unreadable settings no longer block startup or restores (1677024)
- **desktop** Windows and Linux desktop fixes (94a25f4)
- **core,helper** The elevated Core only answers its owner (d780cb8)

## v0.8.99 (2026-10-03)

**Features**

- **editor** Editor word wrap and snippets (e131675)
- **dashboard** More dashboard cards (e62afb7)
- **views** Hide timed-out nodes and search every list (8378c70)
- **ui** Sidebar, floating dock and drag to go back (841d603)
- **ui** New app glyphs, empty states and theme page (ee6a497)
- **overwrite** Invalid override warnings and rule presets (46fb7fe)
- **config** DNS query log and per-key DNS/NTP overrides (a390a42)
- **core** Proxied service checks and outbound IP risk (8068e68)
- **platform** Tray hotkeys, node delays and a delay test (1e97716)

**Bug Fixes**

- **core** A changed resource link is now used by the next sync and by auto update (ff23f30)
- **core** DNS lookups no longer fail on networks that report no DNS servers (e55f6d1)
- **proxies** Smaller icons in icon-only group headers (786a6ab)
- **core,android** Push notifications reconnect in Doze (1e9955d)
- **backup,database** Restores never apply halfway (bee8f24)

## v0.8.98 (2026-09-14)

**Bug Fixes**

- **resources** Refresh the geo file size and time after an update finishes (c5bf5bd)
- **core** Keep the core running while Windows sleeps with the app suspended (60f371a)

## v0.8.97 (2026-09-10)

**Features**

- **ui** Rework the app UI and refresh the localization (26cfbaf)
- **app** Rework the app layer and window handling, and add proxy authentication (aaf934c)
- **desktop** Rework the desktop runners, packaging, and native build (c0fcbc0)
- **android** Rework the Android VPN service and lifecycle handling (ae29f38)
- **plugins** Rework the desktop plugins and add the Helper service and Rust bridge (adf715f)
- **core** Rework the core IPC and process lifecycle (c6eaa0a)

<!-- changelog:frozen -->
<!-- Entries below predate the structured pipeline. Their wording is kept as written; only the heading and list style were normalized. -->

## v0.8.96 (2026-08-17)

- Optimize commented policy
- Fix whole group delay test failing on Windows
- Optimize package icon loading and connections polling

## v0.8.95 (2026-08-14)

- Optimize core service
- Optimize Android TV launcher icon
- Optimize back navigation
- Optimize more details
- Fix some issues
- Optimize app layout
- Optimize focus control
- Adjust android process

## v0.8.94 (2026-07-11)

- Fix macos performance issue
- Support custom global-ua
- Update core
- Optimize some details
- Fix linux silent launching not working

## v0.8.93 (2026-05-29)

- Support custom overwrite
- Support run on demand
- Optimize windows ipc
- Optimize windows arm64
- Optimize build
- Optimize some details
- Update core

## v0.8.92 (2026-02-02)

- Add sqlite store
- Optimize android quick action
- Optimize backup and restore
- Optimize more details

## v0.8.91 (2025-12-12)

- Fix windows some issues
- Optimize overwrite handle
- Optimize access control page
- Optimize some details

## v0.8.90 (2025-10-08)

- Fix android tile service
- Support append system DNS
- Fix some issues
- Update changelog

## v0.8.89 (2025-09-27)

- Fix some issues
- Optimize Windows service mode
- Update core
- Update changelog

## v0.8.88 (2025-09-23)

- Add android separates the core process
- Support core status check and force restart
- Optimize proxies page and access page
- Update flutter and pub dependencies
- Update go version
- Optimize more details
- Update changelog

## v0.8.87 (2025-07-29)

- Optimize desktop view
- Optimize logs, requests, connection pages
- Optimize windows tray auto hide
- Optimize some details
- Update core
- Update changelog

## v0.8.86 (2025-06-15)

- Fix windows tun issues
- Optimize android get system dns
- Optimize more details
- Update changelog

## v0.8.85 (2025-06-07)

- Support override script
- Support proxies search
- Support svg display
- Optimize config persistence
- Add some scenes auto close connections
- Update core
- Optimize more details

## v0.8.84 (2025-05-01)

- Fix windows service verify issues
- Update changelog

## v0.8.83 (2025-05-01)

- Add windows server mode start process verify
- Add linux deb dependencies
- Add backup recovery strategy select
- Support custom text scaling
- Optimize the display of different text scale
- Optimize windows setup experience
- Optimize startTun performance
- Optimize android tv experience
- Optimize default option
- Optimize computed text size
- Optimize hyperOS freeform window
- Add developer mode
- Update core
- Optimize more details
- Add issues template
- Update changelog

## v0.8.82 (2025-04-18)

- Optimize android vpn performance
- Add custom primary color and color scheme
- Add linux nad windows arm release
- Optimize requests and logs page
- Fix map input page delete issues
- Update changelog

## v0.8.81 (2025-04-08)

- Add rule override
- Update core
- Optimize more details
- Update changelog

## v0.8.80 (2025-03-10)

- Optimize dashboard performance
- Fix some issues
- Fix unselected proxy group delay issues
- Fix asn url issues
- Update changelog

## v0.8.79 (2025-03-07)

- Fix tab delay view issues
- Fix tray action issues
- Fix get profile redirect client ua issues
- Fix proxy card delay view issues
- Add Russian, Japanese adaptation
- Fix some issues
- Update changelog

## v0.8.78 (2025-03-05)

- Fix list form input view issues
- Fix traffic view issues
- Update changelog

## v0.8.77 (2025-03-05)

- Optimize performance
- Update core
- Optimize core stability
- Fix linux tun authority check error
- Fix some issues
- Fix scroll physics error
- Update changelog

## v0.8.75 (2025-02-09)

- Add windows storage corruption detection
- Fix core crash caused by windows resource manager restart
- Optimize logs, requests, access to pages
- Fix macos bypass domain issues
- Update changelog

## v0.8.74 (2025-02-03)

- Fix some issues
- Update changelog

## v0.8.73 (2025-02-02)

- Update popup menu
- Add file editor
- Fix android service issues
- Optimize desktop background performance
- Optimize android main process performance
- Optimize delay test
- Optimize vpn protect
- Update changelog

## v0.8.72 (2025-01-10)

- Update core
- Fix some issues
- Update changelog

## v0.8.71 (2025-01-09)

- Remake dashboard
- Optimize theme
- Optimize more details
- Update flutter version
- Update changelog

## v0.8.70 (2024-12-09)

- Support better window position memory
- Add windows arm64 and linux arm64 build script
- Optimize some details

## v0.8.69 (2024-12-06)

- Remake desktop
- Optimize change proxy
- Optimize network check
- Fix fallback issues
- Optimize lots of details
- Update change.yaml
- Fix android tile issues
- Fix windows tray issues
- Support setting bypassDomain
- Update flutter version
- Fix android service issues
- Fix macos dock exit button issues
- Add route address setting
- Optimize provider view
- Update changelog
- Update CHANGELOG.md

## v0.8.67 (2024-11-09)

- Add android shortcuts
- Fix init params issues
- Fix dynamic color issues
- Optimize navigator animate
- Optimize window init
- Optimize fab
- Optimize save

## v0.8.66 (2024-10-26)

- Fix the collapse issues
- Add fontFamily options

## v0.8.65 (2024-10-26)

- Update core version
- Update flutter version
- Optimize ip check
- Optimize url-test

## v0.8.64 (2024-10-12)

- Update release message
- Init auto gen changelog
- Fix windows tray issues
- Fix urltest issues
- Add auto changelog
- Fix windows admin auto launch issues
- Add android vpn options
- Support proxies icon configuration
- Optimize android immersion display
- Fix some issues
- Optimize ip detection
- Support android vpn ipv6 inbound switch
- Support log export
- Optimize more details
- Fix android system dns issues
- Optimize dns default option
- Fix some issues
- Update readme

## v0.8.60 (2024-09-17)

- Fix build error2
- Fix build error
- Support desktop hotkey
- Support android ipv6 inbound
- Support android system dns
- fix some bugs

## v0.8.59 (2024-09-09)

- Fix delete profile error

## v0.8.58 (2024-09-08)

- Fix submit error 2
- Fix submit error
- Optimize DNS strategy
- Fix the problem that the tray is not displayed in some cases
- Optimize tray
- Update core
- Fix some error

## v0.8.57 (2024-09-02)

- Fix tun update issues
- Add DNS override
- Fixed some bugs
- Optimize more detail
- Add Hosts override

## v0.8.56 (2024-08-26)

- fix android tip error
- fix windows auto launch error

## v0.8.55 (2024-08-25)

- Fix windows tray issues
- Optimize windows logic
- Optimize app logic
- Support windows administrator auto launch
- Support android close vpn

## v0.8.53 (2024-08-15)

- Change flutter version
- Support profiles sort
- Support windows country flags display
- Optimize proxies page and profiles page columns

## v0.8.52 (2024-08-11)

- Update flutter version
- Update version
- Update timeout time
- Update access control page
- Fix bug

## v0.8.51 (2024-08-05)

- Optimize provider page
- Optimize delay test
- Support local backup and recovery
- Fix android tile service issues

## v0.8.49 (2024-07-31)

- Fix linux core build error
- Add proxy-only traffic statistics
- Update core
- Optimize more details
- Merge pull request #140 from txyyh/main
- 添加自建 F-Droid 仓库相关 workflow
- Rename readme fingerprint
- Rename workflow deploy repo name
- Add download guide to README
- Add push release files to fdroid-repo

## v0.8.48 (2024-07-25)

- Optimize proxies page
- Fix ua issues
- Optimize more details

## v0.8.47 (2024-07-22)

- Fix windows build error

## v0.8.46 (2024-07-22)

- Update app icon
- Fix desktop backup error
- Optimize request ua
- Change android icon
- Optimize dashboard

## v0.8.44 (2024-07-18)

- Remove request validate certificate
- Sync core

## v0.8.43 (2024-07-18)

- Fix windows error

## v0.8.42 (2024-07-18)

- Fix setup.dart error
- Fix android system proxy not effective
- Add macos arm64

## v0.8.41 (2024-07-17)

- Optimize proxies page
- Support mouse drag scroll
- Adjust desktop ui
- Revert "Fix android vpn issues"
- This reverts commit 891977408e6938e2acd74e9b9adb959c48c79988.

## v0.8.40 (2024-07-15)

- Fix android vpn issues
- Fix android vpn issues
- Rollback partial modification

## v0.8.39 (2024-07-15)

- Fix the problem that ui can't be synchronized when android vpn is occupied by an external
- Override default socksPort,port

## v0.8.38 (2024-07-14)

- Fix fab issues

## v0.8.37 (2024-07-14)

- Update version
- Fix the problem that vpn cannot be started in some cases
- Fix the problem that geodata url does not take effect

## v0.8.36 (2024-07-13)

- Update ua
- Fix change outbound mode without check ip issues
- Separate android ui and vpn
- Fix url validate issues 2
- Add android hidden from the recent task
- Add geoip file
- Support modify geoData URL

## v0.8.35 (2024-07-07)

- Fix url validate issues
- Fix check ip performance problem
- Optimize resources page

## v0.8.34 (2024-07-04)

- Add ua selector
- Support modify test url
- Optimize android proxy
- Fix the error that async proxy provider could not selected the proxy

## v0.8.33 (2024-07-01)

- Fix android proxy error
- Fix submit error
- Add windows tun
- Optimize android proxy
- Optimize change profile
- Update application ua
- Optimize delay test

## v0.8.32 (2024-06-28)

- Fix android repeated request notification issues

## v0.8.31 (2024-06-28)

- Fix memory overflow issues

## v0.8.30 (2024-06-27)

- Optimize proxies expansion panel 2
- Fix android scan qrcode error

## v0.8.29 (2024-06-27)

- Optimize proxies expansion panel
- Fix text error

## v0.8.28 (2024-06-26)

- Optimize proxy
- Optimize delayed sorting performance
- Add expansion panel proxies page
- Support to adjust the proxy card size
- Support to adjust proxies columns number
- Fix autoRun show issues
- Fix Android 10 issues
- Optimize ip show

## v0.8.26 (2024-06-22)

- Add intranet IP display
- Add connections page
- Add search in connections, requests
- Add keyword search in connections, requests, logs
- Add basic viewing editing capabilities
- Optimize update profile

## v0.8.25 (2024-06-19)

- Update version
- Fix the problem of excessive memory usage in traffic usage.
- Add lightBlue theme color
- Fix start unable to update profile issues
- Fix flashback caused by process

## v0.8.23 (2024-06-16)

- Add build version
- Optimize quick start
- Update system default option

## v0.8.22 (2024-06-16)

- Update build.yml
- Fix android vpn close issues
- Add requests page
- Fix checkUpdate dark mode style error
- Fix quickStart error open app
- Add memory proxies tab index
- Support hidden group
- Optimize logs
- Fix externalController hot load error

## v0.8.21 (2024-06-13)

- Add tcp concurrent switch
- Add system proxy switch
- Add geodata loader switch
- Add external controller switch
- Add auto gc on trim memory
- Fix android notification error

## v0.8.20 (2024-06-12)

- Fix ipv6 error
- Fix android udp direct error
- Add ipv6 switch
- Add access all selected button
- Remove android low version splash

## v0.8.19 (2024-06-10)

- Update version
- Add allowBypass
- Fix Android only pick .text file issues

## v0.8.18 (2024-06-09)

- Fix search issues

## v0.8.17 (2024-06-09)

- Fix LoadBalance, Relay load error
- Fix build.yml4
- Fix build.yml3
- Fix build.yml2
- Fix build.yml
- Add search function at access control
- Fix the issues with the profile add button to cover the edit button
- Adapt LoadBalance and Relay
- Add arm
- Fix android notification icon error

## v0.8.16 (2024-06-08)

- Add one-click update all profiles
- Add expire show

## v0.8.15 (2024-06-06)

- Temp remove tun mode
- Remove macos in workflow
- Change go version

## v0.8.14 (2024-06-06)

- Update Version
- Fix tun unable to open

## v0.8.13 (2024-06-06)

- Optimize delay test2
- Optimize delay test
- Add check ip
- add check ip request

## v0.8.12 (2024-06-06)

- Fix the problem that the download of remote resources failed after GeodataMode was turned on, which caused the
  application to flash back.
- Fix edit profile error
- Fix quickStart change proxy error
- Fix core version

## v0.8.10 (2024-06-05)

- Fix core version

## v0.8.9 (2024-06-05)

- Update file_picker
- Add resources page
- Optimize more detail
- Add access selected sorted
- Fix notification duplicate creation issue
- Fix AccessControl click issue

## v0.8.7 (2024-05-31)

- Fix Workflow
- Fix Linux unable to open
- Update README.md 3
- Create LICENSE
- Update README.md 2
- Update README.md
- Optimize workFlow

## v0.8.6 (2024-05-31)

- optimize checkUpdate

## v0.8.5 (2024-05-30)

- Fix submit error

## v0.8.4 (2024-05-30)

- add WebDAV
- add Auto check updates
- Optimize more details
- optimize delayTest

## v0.8.2 (2024-05-15)

- upgrade flutter version

## v0.8.1 (2024-05-15)

- Update kernel
- Add import profile via QR code image

## v0.8.0 (2024-05-11)

- Add compatibility mode and adapt clash scheme.

## v0.7.14 (2024-05-07)

- update Version
- Reconstruction application proxy logic

## v0.7.13 (2024-05-06)

- Fix Tab destroy error

## v0.7.12 (2024-05-06)

- Optimize repeat healthcheck

## v0.7.11 (2024-05-06)

- Optimize Direct mode ui

## v0.7.10 (2024-05-06)

- Optimize Healthcheck
- Remove proxies position animation, improve performance
- Add Telegram Link
- Update healthcheck policy
- New Check URLTest
- Fix the problem of invalid auto-selection

## v0.7.8 (2024-05-05)

- New Async UpdateConfig
- add changeProfileDebounce
- Update Workflow
- Fix ChangeProfile block
- Fix Release Message Error

## v0.7.7 (2024-05-04)

- Update Selector 2

## v0.7.6 (2024-05-04)

- Update Version
- Fix Proxies Select Error

## v0.7.5 (2024-05-03)

- Fix the problem that the proxy group is empty in global mode.
- Fix the problem that the proxy group is empty in global mode.

## v0.7.4 (2024-05-03)

- Add ProxyProvider2

## v0.7.3 (2024-05-03)

- Add ProxyProvider
- Update Version
- Update ProxyGroup Sort
- Fix Android quickStart VpnService some problems

## v0.7.1 (2024-05-01)

- Update version
- Set Android notification low importance
- Fix the issue that VpnService can't be closed correctly in special cases
- Fix the problem that TileService is not destroyed correctly in some cases
- Adjust tab animation defaults
- Add Telegram in README_zh_CN.md
- Add Telegram

## v0.7.0 (2024-04-30)

- update mobile_scanner
- Initial commit
