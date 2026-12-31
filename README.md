# Build Your Own Crew 0.2.3

Run a named crew while keeping your allies managed by Night City Allies.

**[Download the latest installable ZIP](https://github.com/jdalfonso4341/BuildYourOwnCrew/releases/latest)** · [Report a bug](https://github.com/jdalfonso4341/BuildYourOwnCrew/issues) · [Support on Ko-fi](https://ko-fi.com/M4M6132FOE)

## Install

Download the named mod ZIP under **Assets**. Install [Night City Allies](https://www.nexusmods.com/cyberpunk2077/mods/27625), [Backup](https://www.nexusmods.com/cyberpunk2077/mods/41888), [Garage Bridge](https://www.nexusmods.com/cyberpunk2077/mods/38587), [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) and [Native Settings UI](https://www.nexusmods.com/cyberpunk2077/mods/3518) with their requirements.

Give this addon higher file priority than its requirements in your mod manager. The ZIP uses the game's normal `r6` and `bin` folders. Replace an older addon installation instead of merging its old files. No setup script is needed.

AV calls additionally require [NCA AV System](https://www.nexusmods.com/cyberpunk2077/mods/29415), Drive an Aerial Vehicle and AudioXL with their dependencies. In the existing AV settings, leave the smoke/recon grenade call-in trigger enabled. The quick call uses that listener without spawning a grenade or consuming an item.

Tested with Cyberpunk 2077 2.51, NCA 1.6.12, Backup runtime 1.3.4, Garage Bridge 1.2.1 and AV System 2.0, with their normal framework requirements.

## Use

- NCA website > Database: enter a crew name and select Save crew name. Recruited human allies receive that affiliation and use NCA's Mercenary category, existing mission eligibility and wages.
- Select a hired human ally, edit Mercenary name and select Rename. Individual names appear in NCA, squad labels and interaction prompts and persist in the save. Individual scanner names remain unchanged.
- **F6 menu:** **AV TEAM** is first and selected automatically. Open F6 and left-click to pop the AV addon's red smoke signal and call its existing team. Use an open outdoor landing area. The menu closes and the AV handles its normal approach and landing. No grenade needs to be equipped or consumed. Backup's ground teams and HQ page remain available.
- Quick call: **Shift+F6** works immediately, including on a fresh installation. Change the key and its Shift requirement under **Pause menu > Mods > Build Your Own Crew** (Native Settings UI). No CET binding is needed. Configure teams using the existing Backup/AV menus.
- NCA website > Vehicles: assign occupants to a shared vehicle. The first drives; other NPCs fill the remaining seats. Four seats means one driver and three passengers. Select an occupant again to remove them; removing the driver promotes the next occupant.

Existing saved crew names, individual names and passenger assignments use the same saved data as earlier versions. Appearance, voice, equipment and progression remain under their existing providers/NCA.

## Compatibility

The addon extends NCA's existing systems and website. It is an alternative to the crew features of Living Gangs or CyberBane for players who want allies to stay under NCA management. Existing NCA addons can continue accessing those allies. Compatibility with every addon or later dependency version is not guaranteed.

NCA, Backup, Garage Bridge and AV System remain separate dependencies. This addon contains no original dependency files and does not modify them. It preserves their menus and uses their existing dispatch, mission, equipment and progression systems.

To uninstall, remove the addon's `r6/scripts/BuildYourOwnCrew` and CET `mods/BuildYourOwnCrew` folders, or disable it in your mod manager. Changes already written to NCA's character registry, such as Mercenary categories and names, are not automatically reversed.

## Credits

Night City Allies by Andre Fuchs; NCA Backup, NCA Garage Bridge and NCA AV System by their respective authors. These are separate dependencies. See NOTICES.md for NCA's source permission and distribution terms. Living Gangs and CyberBane were reviewed for ideas; their files are not included. The cover was created with OpenAI image generation.
