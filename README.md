# Arcanum Travel

A Mage addon for **EllesmereUI DataBars** in World of Warcraft Retail. One Broker Plugin block puts your personal **Teleport** list and your group **Portal** list side by side on the bar. Click either spell to open just its destinations, then click a city to cast.

> **Arcanum Travel is an independently developed community addon compatible with EllesmereUI DataBars.** It is not affiliated with, endorsed by, or maintained by the EllesmereUI development team.

[Download Arcanum Travel v0.1.2](https://github.com/Ozanaltin/ArcanumTravel/raw/refs/heads/main/downloads/ArcanumTravel-0.1.2.zip) · [Report an issue](https://github.com/Ozanaltin/ArcanumTravel/issues)

## Set up the block

1. Close WoW and extract the download into `_retail_/Interface/AddOns/`. The file `ArcanumTravel.toc` should sit directly inside `AddOns/ArcanumTravel/`.
2. Log in on a Mage with **Arcanum Travel** and **EllesmereUI DataBars** enabled.
3. Type `/eui`, open **DataBars**, select your bar, and click **+**.
4. Add **Broker Plugin** and select **Arcanum Travel** in the Plugin dropdown.

## Choose what appears

| Show Icon | Show Text | Result |
| --- | --- | --- |
| On | On | Both spell icons and names |
| On | Off | Two clickable icons, Teleport on the left and Portal on the right |
| Off | On | Two clickable spell names |
| Off | Off | Both spell icons and names hidden |

The lists follow the spells your Mage has learned. Dalaran in Northrend and Dalaran in the Broken Isles have separate labels. Ancient Dalaran is marked in amber to warn you about the drop above the crater.

Click the other spell to switch lists. Click the same spell again, press Escape, or click outside to close the menu. The menu also closes when combat starts.

## Commands

- `/atravel` opens Teleport.
- `/atravel portal` opens Portal.
- `/atravel status` refreshes your spell list and prints the counts.

## Compatibility

Built for WoW Retail 12.1.7 and tested with EllesmereUI DataBars 10.2.3. DataBars supplies LibDataBroker. The addon reads the DataBars layout and theme to display both spells. It makes no edits to EllesmereUI files, profiles, action bars, or keybindings.

For support, [report an issue to Ozanarath](https://github.com/Ozanaltin/ArcanumTravel/issues). Include your WoW and EllesmereUI versions, your display settings, and what happened when you clicked the block.

## Support Arcanum Travel

Tips go to Ozanarath for developing Arcanum Travel independently. This page supports Arcanum Travel only.

[☕ Buy me a coffee](https://buymeacoffee.com/ozanaltin)
