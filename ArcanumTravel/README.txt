Arcanum Travel 0.1.2
World of Warcraft Retail | Midnight 12.1.7

Installation

1. Close World of Warcraft. Extract the ArcanumTravel folder directly into
   World of Warcraft\_retail_\Interface\AddOns\
   Check that AddOns\ArcanumTravel\ArcanumTravel.toc exists.
2. Start WoW and enable Arcanum Travel and EllesmereUI DataBars on a Mage.
3. Type /eui, open DataBars and select the bar you want to use.
4. Click +, choose Broker Plugin, then choose Arcanum Travel in Plugin.
   Leave Show Icon and Show Text on to see both icons and spell names.
   You only need one block.

Using the menu

Click Teleport to see your personal destinations. Click Portal to see your
group destinations. Each icon and its text open the same list. Select a
destination to cast. Clicking the other label switches lists immediately.
In EllesmereUI DataBars, Show Icon controls both icons and Show Text
controls both spell names. With only the icons visible, click the left
icon for Teleport or the right icon for Portal. Right-click also opens
Portal in this mode. With only text visible, click either spell name.
Leave at least one of the two switches enabled to see your travel options.
Hover over a destination to see the spell tooltip.
The amber Dalaran Crater entries lead to a drop. They are separate from
Dalaran in Northrend and Dalaran in the Broken Isles.

Click the same label again, click outside, or press Escape to close the list.
The menu closes in combat. Only Mages register this broker.

Troubleshooting

/atravel opens the Teleport list in the center of your screen.
/atravel portal opens the Portal list.
/atravel status refreshes the spell list and prints the learned spell counts.

If the plugin is missing, check the addon folder and make sure DataBars is
enabled. Open the Plugin dropdown again on a Mage. EllesmereUI DataBars
10.2.3 provides LibDataBroker-1.1. No separate library install is needed.

Arcanum Travel is independent. It uses the standard LibDataBroker interface
and reads the active style when available. It has no saved variables and
does not patch EllesmereUI, change your layout, or alter keybindings.
To uninstall, remove the block in DataBars, then remove the ArcanumTravel
folder with WoW closed.
