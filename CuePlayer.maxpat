{
	"patcher": {
		"fileversion": 1,
		"appversion": {
			"major": 8,
			"minor": 1,
			"revision": 2,
			"architecture": "x64",
			"modernui": 1
		},
		"classnamespace": "box",
		"rect": [
			120.0,
			120.0,
			640.0,
			480.0
		],
		"openrect": [
			0.0,
			0.0,
			0.0,
			240.0
		],
		"bglocked": 0,
		"openinpresentation": 1,
		"default_fontsize": 10.0,
		"default_fontface": 0,
		"default_fontname": "Arial Bold",
		"gridonopen": 1,
		"gridsize": [
			8.0,
			8.0
		],
		"gridsnaponopen": 1,
		"objectsnaponopen": 1,
		"statusbarvisible": 2,
		"toolbarvisible": 1,
		"lefttoolbarpinned": 0,
		"toptoolbarpinned": 0,
		"righttoolbarpinned": 0,
		"bottomtoolbarpinned": 0,
		"toolbars_unpinned_last_save": 0,
		"tallnewobj": 0,
		"boxanimatetime": 500,
		"enablehscroll": 1,
		"enablevscroll": 1,
		"devicewidth": 480.0,
		"description": "Play semantic cue points stored in WAV cue chunks via MIDI notes.",
		"digest": "",
		"tags": "",
		"style": "",
		"subpatcher_template": "",
		"title": "CuePlayer",
		"boxes": [
			{
				"box": {
					"id": "obj-title",
					"maxclass": "live.comment",
					"patching_rect": [
						16.0,
						16.0,
						448.0,
						18.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"text": "CuePlayer  -  drop a WAV with cue markers, play pads C3..",
					"textjustification": 0,
					"presentation": 1,
					"presentation_rect": [
						12,
						8,
						456,
						18
					],
					"fontsize": 11.0
				}
			},
			{
				"box": {
					"id": "obj-drop",
					"maxclass": "dropfile",
					"patching_rect": [
						16.0,
						44.0,
						92.0,
						64.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"types": [],
					"rounded": 4.0,
					"bordercolor": [
						0.45,
						0.45,
						0.45,
						1.0
					],
					"presentation": 1,
					"presentation_rect": [
						12,
						34,
						96,
						64
					]
				}
			},
			{
				"box": {
					"id": "obj-hint",
					"maxclass": "live.comment",
					"patching_rect": [
						16.0,
						114.0,
						92.0,
						70.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"text": "Drop WAV here\n\nMIDI C3 = cue 1\nC#3 = cue 2\nD3 = cue 3 ...",
					"textjustification": 0,
					"presentation": 1,
					"presentation_rect": [
						12,
						104,
						96,
						70
					],
					"fontsize": 9.0
				}
			},
			{
				"box": {
					"id": "obj-wave",
					"maxclass": "jsui",
					"patching_rect": [
						116.0,
						34.0,
						352.0,
						100.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"filename": "cueview.js",
					"border": 0,
					"ignoreclick": 0,
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						116,
						34,
						352,
						100
					]
				}
			},
			{
				"box": {
					"id": "obj-pos",
					"maxclass": "textedit",
					"patching_rect": [
						116.0,
						140.0,
						352.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 4,
					"outlettype": [
						"",
						"int",
						"",
						""
					],
					"text": "ready",
					"readonly": 1,
					"fontname": "Consolas",
					"fontsize": 11.0,
					"wordwrap": 0,
					"autoscroll": 1,
					"bgcolor": [
						0.07,
						0.07,
						0.07,
						1.0
					],
					"textcolor": [
						1.0,
						0.85,
						0.4,
						1.0
					],
					"rounded": 4.0,
					"presentation": 1,
					"presentation_rect": [
						116,
						140,
						352,
						22
					]
				}
			},
			{
				"box": {
					"id": "obj-text",
					"maxclass": "textedit",
					"patching_rect": [
						12.0,
						168.0,
						456.0,
						160.0
					],
					"numinlets": 1,
					"numoutlets": 4,
					"outlettype": [
						"",
						"int",
						"",
						""
					],
					"text": "Drop a WAV file with cue markers (cue + LIST/adtl) here",
					"readonly": 1,
					"fontname": "Consolas",
					"fontsize": 11.0,
					"wordwrap": 0,
					"autoscroll": 1,
					"bgcolor": [
						0.1,
						0.1,
						0.1,
						1.0
					],
					"textcolor": [
						0.92,
						0.92,
						0.92,
						1.0
					],
					"rounded": 4.0,
					"presentation": 1,
					"presentation_rect": [
						12,
						168,
						456,
						160
					]
				}
			},
			{
				"box": {
					"id": "obj-parse",
					"maxclass": "newobj",
					"patching_rect": [
						130.0,
						246.0,
						100.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend parse",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-notein",
					"maxclass": "newobj",
					"patching_rect": [
						20.0,
						340.0,
						60.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"int",
						"int",
						"int"
					],
					"text": "notein",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pack",
					"maxclass": "newobj",
					"patching_rect": [
						100.0,
						340.0,
						70.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"text": "pack i i",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-note",
					"maxclass": "newobj",
					"patching_rect": [
						190.0,
						340.0,
						100.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend note",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-node",
					"maxclass": "newobj",
					"patching_rect": [
						310.0,
						290.0,
						230.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"text": "node.script cueplayer.js @autostart 1",
					"fontname": "Arial Bold",
					"fontsize": 10.0,
					"saved_object_attributes": {
						"autostart": 1,
						"defer": 0,
						"watch": 0
					}
				}
			},
			{
				"box": {
					"id": "obj-route",
					"maxclass": "newobj",
					"patching_rect": [
						310.0,
						330.0,
						330.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 6,
					"outlettype": [
						"",
						"",
						"",
						"",
						"",
						""
					],
					"text": "route to_ui to_play to_buf to_wave to_status",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-buffer",
					"maxclass": "newobj",
					"patching_rect": [
						310.0,
						370.0,
						150.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"float",
						"bang"
					],
					"text": "buffer~ cueaudio 0 2",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-play",
					"maxclass": "newobj",
					"patching_rect": [
						310.0,
						410.0,
						150.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"signal",
						"signal",
						"bang"
					],
					"text": "play~ cueaudio 2",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-plugout",
					"maxclass": "newobj",
					"patching_rect": [
						500.0,
						410.0,
						80.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						"signal"
					],
					"text": "plugout~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-sync",
					"maxclass": "newobj",
					"patching_rect": [
						310.0,
						450.0,
						90.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 9,
					"outlettype": [
						"int",
						"int",
						"int",
						"float",
						"list",
						"float",
						"float",
						"int",
						"int"
					],
					"text": "plugsync~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-change",
					"maxclass": "newobj",
					"patching_rect": [
						420.0,
						450.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"text": "change",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-transport",
					"maxclass": "newobj",
					"patching_rect": [
						510.0,
						450.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend transport",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-midiin",
					"maxclass": "newobj",
					"patching_rect": [
						20.0,
						490.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"text": "midiin",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-midiparse",
					"maxclass": "newobj",
					"patching_rect": [
						110.0,
						490.0,
						90.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 7,
					"outlettype": [
						"",
						"",
						"",
						"int",
						"int",
						"int",
						"int"
					],
					"text": "midiparse",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-ccroute",
					"maxclass": "newobj",
					"patching_rect": [
						220.0,
						490.0,
						90.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"text": "route 123",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-cc123",
					"maxclass": "newobj",
					"patching_rect": [
						330.0,
						490.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend cc123",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"source": [
						"obj-drop",
						0
					],
					"destination": [
						"obj-parse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-parse",
						0
					],
					"destination": [
						"obj-node",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-notein",
						0
					],
					"destination": [
						"obj-pack",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-notein",
						1
					],
					"destination": [
						"obj-pack",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pack",
						0
					],
					"destination": [
						"obj-note",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-note",
						0
					],
					"destination": [
						"obj-node",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-node",
						0
					],
					"destination": [
						"obj-route",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						0
					],
					"destination": [
						"obj-text",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						1
					],
					"destination": [
						"obj-play",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						2
					],
					"destination": [
						"obj-buffer",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						3
					],
					"destination": [
						"obj-wave",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						4
					],
					"destination": [
						"obj-pos",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-wave",
						0
					],
					"destination": [
						"obj-node",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-sync",
						0
					],
					"destination": [
						"obj-change",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-change",
						0
					],
					"destination": [
						"obj-transport",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-transport",
						0
					],
					"destination": [
						"obj-node",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-midiin",
						0
					],
					"destination": [
						"obj-midiparse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-midiparse",
						2
					],
					"destination": [
						"obj-ccroute",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-ccroute",
						0
					],
					"destination": [
						"obj-cc123",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-cc123",
						0
					],
					"destination": [
						"obj-node",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-play",
						0
					],
					"destination": [
						"obj-plugout",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-play",
						1
					],
					"destination": [
						"obj-plugout",
						1
					]
				}
			}
		],
		"dependency_cache": [],
		"latency": 0,
		"project": {
			"version": 1,
			"creationdate": 3590052838,
			"modificationdate": 3590052838,
			"viewrect": [
				0.0,
				0.0,
				300.0,
				500.0
			],
			"autoorganize": 1,
			"hideprojectwindow": 1,
			"showdependencies": 1,
			"autolocalize": 0,
			"contents": {
				"patchers": {}
			},
			"layout": {},
			"searchpath": {},
			"detailsvisible": 0,
			"amxdtype": 1768515945,
			"readonly": 0,
			"devpathtype": 0,
			"devpath": ".",
			"sortmode": 0,
			"viewmode": 0
		},
		"autosave": 0
	}
}