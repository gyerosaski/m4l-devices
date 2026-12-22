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
			1180.0,
			860.0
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
		"description": "Play semantic cue points stored in WAV cue chunks via MIDI notes; per-cue Gate/Fade/Reverse/Pitch/Warp inspector; global varispeed/pitchshift~ pitch algorithm.",
		"digest": "",
		"tags": "",
		"style": "",
		"subpatcher_template": "",
		"title": "CueSampler",
		"boxes": [
			{
				"box": {
					"id": "obj-title",
					"maxclass": "live.comment",
					"patching_rect": [
						12.0,
						4.0,
						62.0,
						18.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"text": "CueSampler",
					"textjustification": 0,
					"presentation": 1,
					"presentation_rect": [
						12,
						4,
						62,
						18
					],
					"fontsize": 10.0,
					"parameter_enable": 0
				}
			},
			{
				"box": {
					"id": "obj-name",
					"maxclass": "textedit",
					"patching_rect": [
						78.0,
						3.0,
						252.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 4,
					"outlettype": [
						"",
						"int",
						"",
						""
					],
					"text": "",
					"keymode": 1,
					"outputmode": 1,
					"fontname": "Arial",
					"fontsize": 10.0,
					"wordwrap": 0,
					"autoscroll": 1,
					"bgcolor": [
						0.16,
						0.16,
						0.19,
						1.0
					],
					"textcolor": [
						0.96,
						0.96,
						0.96,
						1.0
					],
					"rounded": 3.0,
					"presentation": 1,
					"presentation_rect": [
						78.0,
						3.0,
						252.0,
						20.0
					],
					"parameter_enable": 0,
					"annotation_name": "Region Name",
					"annotation": "Name of the selected region. Press SET or Enter to rename.",
					"hint": "Name of the selected region. Press SET or Enter to rename."
				}
			},
			{
				"box": {
					"id": "obj-btn-setname",
					"maxclass": "textbutton",
					"patching_rect": [
						334.0,
						3.0,
						38.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"int"
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						334.0,
						3.0,
						38.0,
						20.0
					],
					"text": "SET",
					"fontname": "Arial Bold",
					"fontsize": 8.5,
					"rounded": 4.0,
					"bgcolor": [
						0.22,
						0.24,
						0.28,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"annotation_name": "SET",
					"annotation": "Rename selected region to the name in the field.",
					"hint": "Rename selected region to the name in the field."
				}
			},
			{
				"box": {
					"id": "obj-btn-del",
					"maxclass": "textbutton",
					"patching_rect": [
						376.0,
						3.0,
						46.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"int"
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						376.0,
						3.0,
						46.0,
						20.0
					],
					"text": "DEL",
					"fontname": "Arial Bold",
					"fontsize": 8.5,
					"rounded": 4.0,
					"bgcolor": [
						0.38,
						0.18,
						0.18,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"annotation_name": "DEL",
					"annotation": "Delete the selected region and its pitch variants.",
					"hint": "Delete the selected region and its pitch variants."
				}
			},
			{
				"box": {
					"id": "obj-btn-pop",
					"maxclass": "textbutton",
					"patching_rect": [
						426.0,
						3.0,
						28.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"int"
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						426.0,
						3.0,
						28.0,
						20.0
					],
					"text": "⧉",
					"fontname": "Segoe UI Symbol",
					"fontsize": 10.0,
					"rounded": 4.0,
					"bgcolor": [
						0.22,
						0.24,
						0.28,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"annotation": "Open the detached POP-OUT window.",
					"annotation_name": "POP-OUT",
					"hint": "Open the detached POP-OUT window."
				}
			},
			{
				"box": {
					"id": "obj-drop",
					"maxclass": "dropfile",
					"patching_rect": [
						12.0,
						26.0,
						456.0,
						66.0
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
					"ignoreclick": 1,
					"presentation": 1,
					"presentation_rect": [
						12,
						26,
						456,
						66
					],
					"annotation_name": "Waveform",
					"annotation": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Ctrl+wheel to zoom.",
					"hint": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Ctrl+wheel to zoom."
				}
			},
			{
				"box": {
					"id": "obj-wave",
					"maxclass": "jsui",
					"patching_rect": [
						12.0,
						26.0,
						456.0,
						66.0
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
						12,
						26,
						456,
						66
					],
					"annotation_name": "Waveform",
					"annotation": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Ctrl+wheel to zoom.",
					"hint": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Ctrl+wheel to zoom."
				}
			},
			{
				"box": {
					"id": "obj-pos",
					"maxclass": "textedit",
					"patching_rect": [
						12.0,
						96.0,
						456.0,
						18.0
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
					"fontsize": 10.0,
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
						12,
						96,
						456,
						18
					]
				}
			},
			{
				"box": {
					"id": "lbl-mode",
					"maxclass": "live.comment",
					"patching_rect": [
						12.0,
						118.0,
						44.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						118.0,
						44.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "MODE",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-rev",
					"maxclass": "live.comment",
					"patching_rect": [
						60.0,
						118.0,
						24.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						60.0,
						118.0,
						24.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "REV",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-fadein",
					"maxclass": "live.comment",
					"patching_rect": [
						88.0,
						118.0,
						44.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						88.0,
						118.0,
						44.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "FADE IN",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-fadeout",
					"maxclass": "live.comment",
					"patching_rect": [
						136.0,
						118.0,
						44.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						136.0,
						118.0,
						44.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "FADE OUT",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-warp",
					"maxclass": "live.comment",
					"patching_rect": [
						184.0,
						118.0,
						26.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						184.0,
						118.0,
						26.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "WARP",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-beats",
					"maxclass": "live.comment",
					"patching_rect": [
						214.0,
						118.0,
						36.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						214.0,
						118.0,
						36.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "BEATS",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-pitch",
					"maxclass": "live.comment",
					"patching_rect": [
						258.0,
						118.0,
						44.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						258.0,
						118.0,
						44.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "PITCH",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-pitchalg",
					"maxclass": "live.comment",
					"patching_rect": [
						306.0,
						118.0,
						64.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						306.0,
						118.0,
						64.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "PITCH ALG",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-pitchqual",
					"maxclass": "live.comment",
					"patching_rect": [
						374.0,
						118.0,
						50.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						374.0,
						118.0,
						50.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "QUALITY",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "lbl-gain",
					"maxclass": "live.comment",
					"patching_rect": [
						432.0,
						118.0,
						36.0,
						10.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"presentation": 1,
					"presentation_rect": [
						432.0,
						118.0,
						36.0,
						10.0
					],
					"parameter_enable": 0,
					"text": "GAIN",
					"fontsize": 8.0,
					"fontname": "Arial",
					"textcolor": [
						0.58,
						0.6,
						0.64,
						1.0
					],
					"textjustification": 1
				}
			},
			{
				"box": {
					"id": "obj-mode",
					"maxclass": "live.tab",
					"patching_rect": [
						12.0,
						132.0,
						44.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						132.0,
						44.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Mode",
							"parameter_shortname": "Mode",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"TRIG",
								"GATE"
							]
						}
					},
					"varname": "Cue_Mode",
					"fontname": "Arial Bold",
					"fontsize": 8.0,
					"num_lines_patching": 2,
					"num_lines_presentation": 2,
					"multiline": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"annotation_name": "MODE",
					"annotation": "Trigger plays the whole region. Gate plays while the pad is held; note-off uses FADE OUT as release.",
					"hint": "Trigger plays the whole region. Gate plays while the pad is held; note-off uses FADE OUT as release."
				}
			},
			{
				"box": {
					"id": "obj-reverse",
					"maxclass": "live.toggle",
					"patching_rect": [
						60.0,
						132.0,
						24.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"presentation": 1,
					"presentation_rect": [
						60.0,
						132.0,
						24.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Reverse",
							"parameter_shortname": "Reverse",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "Cue_Reverse",
					"annotation_name": "REV",
					"annotation": "Reverse playback of the selected region.",
					"hint": "Reverse playback of the selected region."
				}
			},
			{
				"box": {
					"id": "obj-fadein",
					"maxclass": "live.numbox",
					"patching_rect": [
						88.0,
						132.0,
						44.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						88.0,
						132.0,
						44.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Fade In",
							"parameter_shortname": "Fade In",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 5000.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0
						}
					},
					"varname": "Cue_Fade_In",
					"fontsize": 8.0,
					"annotation_name": "FADE IN",
					"annotation": "Fade-in time in ms (0-5000).",
					"hint": "Fade-in time in ms (0-5000)."
				}
			},
			{
				"box": {
					"id": "obj-fadeout",
					"maxclass": "live.numbox",
					"patching_rect": [
						136.0,
						132.0,
						44.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						136.0,
						132.0,
						44.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Fade Out",
							"parameter_shortname": "Fade Out",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 5000.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0
						}
					},
					"varname": "Cue_Fade_Out",
					"fontsize": 8.0,
					"annotation_name": "FADE OUT",
					"annotation": "Fade-out time in ms (0-5000); also Gate release time.",
					"hint": "Fade-out time in ms (0-5000); also Gate release time."
				}
			},
			{
				"box": {
					"id": "obj-warp",
					"maxclass": "live.toggle",
					"patching_rect": [
						184.0,
						132.0,
						26.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"presentation": 1,
					"presentation_rect": [
						184.0,
						132.0,
						26.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Warp",
							"parameter_shortname": "Warp",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "Cue_Warp",
					"annotation_name": "WARP",
					"annotation": "Warp selected region to fit BEATS at host tempo.",
					"hint": "Warp selected region to fit BEATS at host tempo."
				}
			},
			{
				"box": {
					"id": "obj-warpbeats",
					"maxclass": "live.numbox",
					"patching_rect": [
						214.0,
						132.0,
						36.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						214.0,
						132.0,
						36.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Warp Beats",
							"parameter_shortname": "Warp Beats",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 64.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0
						}
					},
					"varname": "Cue_Warp_Beats",
					"fontsize": 8.0,
					"annotation_name": "BEATS",
					"annotation": "Warp length in beats (0 = Warp off).",
					"hint": "Warp length in beats (0 = Warp off)."
				}
			},
			{
				"box": {
					"id": "obj-pitch",
					"maxclass": "live.numbox",
					"patching_rect": [
						258.0,
						132.0,
						44.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						258.0,
						132.0,
						44.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cue Pitch",
							"parameter_shortname": "Pitch",
							"parameter_type": 0,
							"parameter_mmin": -48.0,
							"parameter_mmax": 48.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0
						}
					},
					"varname": "Cue_Pitch",
					"fontsize": 8.0,
					"annotation_name": "PITCH",
					"annotation": "Pitch offset in semitones for the selected pitch variant (-48 to +48).",
					"hint": "Pitch offset in semitones for the selected pitch variant (-48 to +48)."
				}
			},
			{
				"box": {
					"id": "obj-pitchmode",
					"maxclass": "live.tab",
					"patching_rect": [
						306.0,
						132.0,
						64.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						306.0,
						132.0,
						64.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Pitch Algorithm",
							"parameter_shortname": "Pitch Alg",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"VARISPEED",
								"PITCHSHIFT~"
							]
						}
					},
					"varname": "Pitch_Algorithm",
					"fontname": "Arial Bold",
					"fontsize": 8.0,
					"num_lines_patching": 2,
					"num_lines_presentation": 2,
					"multiline": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"annotation_name": "PITCH ALG",
					"annotation": "VARISPEED changes pitch with playback speed. PITCHSHIFT~ shifts pitch and keeps the duration.",
					"hint": "VARISPEED changes pitch with playback speed. PITCHSHIFT~ shifts pitch and keeps the duration."
				}
			},
			{
				"box": {
					"id": "obj-pitchquality",
					"maxclass": "live.menu",
					"patching_rect": [
						374.0,
						132.0,
						50.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						374.0,
						132.0,
						50.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Pitch Quality",
							"parameter_shortname": "Pitch Quality",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 3.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"BASIC",
								"GOOD",
								"BETTER",
								"BEST"
							]
						}
					},
					"varname": "Pitch_Quality",
					"fontsize": 8.0,
					"annotation_name": "QUALITY",
					"annotation": "pitchshift~ quality: BASIC, GOOD, BETTER or BEST.",
					"hint": "pitchshift~ quality: BASIC, GOOD, BETTER or BEST."
				}
			},
			{
				"box": {
					"id": "obj-gain",
					"maxclass": "live.dial",
					"patching_rect": [
						432.0,
						132.0,
						36.0,
						36.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						432.0,
						132.0,
						36.0,
						36.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Gain",
							"parameter_shortname": "Gain",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								1.0
							],
							"parameter_unitstyle": 0.0
						}
					},
					"varname": "Gain",
					"fontsize": 8.0,
					"showname": 0,
					"annotation_name": "GAIN",
					"annotation": "Device output gain (0-2).",
					"hint": "Device output gain (0-2)."
				}
			},
			{
				"box": {
					"id": "obj-parse",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						300.0,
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
					"id": "obj-node",
					"maxclass": "newobj",
					"patching_rect": [
						180.0,
						300.0,
						230.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"text": "node.script cuesampler.js @autostart 1",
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
						180.0,
						340.0,
						520.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 11,
					"outlettype": [
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						""
					],
					"text": "route to_ui to_play to_rate to_env to_buf to_wave to_status to_insp to_state to_dsp",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-insproute",
					"maxclass": "newobj",
					"patching_rect": [
						700.0,
						300.0,
						650.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 14,
					"outlettype": [
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						""
					],
					"text": "route mode reverse pitch fadein fadeout warp warpbeats name pitchmode pitchquality slotinfo variantinfo nameclear",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-mode",
					"maxclass": "newobj",
					"patching_rect": [
						700.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-reverse",
					"maxclass": "newobj",
					"patching_rect": [
						762.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-pitch",
					"maxclass": "newobj",
					"patching_rect": [
						824.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-fadein",
					"maxclass": "newobj",
					"patching_rect": [
						886.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-fadeout",
					"maxclass": "newobj",
					"patching_rect": [
						948.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-warp",
					"maxclass": "newobj",
					"patching_rect": [
						1010.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-warpbeats",
					"maxclass": "newobj",
					"patching_rect": [
						1072.0,
						340.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-name",
					"maxclass": "newobj",
					"patching_rect": [
						700.0,
						374.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-pitchmode",
					"maxclass": "newobj",
					"patching_rect": [
						762.0,
						374.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-set-pitchquality",
					"maxclass": "newobj",
					"patching_rect": [
						824.0,
						374.0,
						64.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-msg-nameclear",
					"maxclass": "message",
					"patching_rect": [
						1444.0,
						340.0,
						70.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "clear",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-route-text",
					"maxclass": "newobj",
					"patching_rect": [
						700.0,
						420.0,
						90.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"text": "route text",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-rename",
					"maxclass": "newobj",
					"patching_rect": [
						810.0,
						420.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend rename",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-key",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						1040.0,
						50.0,
						22.0
					],
					"numinlets": 0,
					"numoutlets": 4,
					"outlettype": [
						"int",
						"int",
						"int",
						"int"
					],
					"text": "key",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-keyup",
					"maxclass": "newobj",
					"patching_rect": [
						100.0,
						1040.0,
						50.0,
						22.0
					],
					"numinlets": 0,
					"numoutlets": 4,
					"outlettype": [
						"int",
						"int",
						"int",
						"int"
					],
					"text": "keyup",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-keydown",
					"maxclass": "newobj",
					"patching_rect": [
						160.0,
						1040.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend keydown",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-keyup",
					"maxclass": "newobj",
					"patching_rect": [
						300.0,
						1040.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend keyup",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-mode",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue mode",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-reverse",
					"maxclass": "newobj",
					"patching_rect": [
						168.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue reverse",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-pitch",
					"maxclass": "newobj",
					"patching_rect": [
						296.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue pitch",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-fadein",
					"maxclass": "newobj",
					"patching_rect": [
						424.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue fadein",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-fadeout",
					"maxclass": "newobj",
					"patching_rect": [
						552.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue fadeout",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-warp",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue warp",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-setcue-warpbeats",
					"maxclass": "newobj",
					"patching_rect": [
						808.0,
						680.0,
						124.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setcue warpbeats",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-pitchmode",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						720.0,
						140.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setpitchmode",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-pitchquality",
					"maxclass": "newobj",
					"patching_rect": [
						200.0,
						720.0,
						150.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend setpitchquality",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-msg-delsel",
					"maxclass": "message",
					"patching_rect": [
						40.0,
						1140.0,
						120.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "delselected",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-buffer",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						420.0,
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
					"id": "obj-groove",
					"maxclass": "newobj",
					"patching_rect": [
						240.0,
						420.0,
						150.0,
						22.0
					],
					"numinlets": 3,
					"numoutlets": 3,
					"outlettype": [
						"signal",
						"signal",
						"signal"
					],
					"text": "groove~ cueaudio 2",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-sigrate",
					"maxclass": "newobj",
					"patching_rect": [
						240.0,
						380.0,
						60.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "sig~ 1",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-envline",
					"maxclass": "newobj",
					"patching_rect": [
						430.0,
						420.0,
						50.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "line~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-gainline",
					"maxclass": "newobj",
					"patching_rect": [
						490.0,
						420.0,
						50.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "line~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-envgain",
					"maxclass": "newobj",
					"patching_rect": [
						560.0,
						420.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-mulL",
					"maxclass": "newobj",
					"patching_rect": [
						620.0,
						420.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-mulR",
					"maxclass": "newobj",
					"patching_rect": [
						670.0,
						420.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-plugout",
					"maxclass": "newobj",
					"patching_rect": [
						730.0,
						420.0,
						60.0,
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
					"id": "obj-loadbang",
					"maxclass": "newobj",
					"patching_rect": [
						430.0,
						340.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"bang"
					],
					"text": "loadbang",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-env0",
					"maxclass": "message",
					"patching_rect": [
						520.0,
						340.0,
						30.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "0",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-gain1",
					"maxclass": "message",
					"patching_rect": [
						560.0,
						340.0,
						30.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "1",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-dsproute",
					"maxclass": "newobj",
					"patching_rect": [
						40.0,
						1180.0,
						180.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 5,
					"outlettype": [
						"",
						"",
						"",
						"",
						""
					],
					"text": "route pitch dry wet quality",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-qualpre",
					"maxclass": "newobj",
					"patching_rect": [
						240.0,
						1300.0,
						120.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend quality",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pitchsig",
					"maxclass": "newobj",
					"patching_rect": [
						220.0,
						1180.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "sig~ 1",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-dryline",
					"maxclass": "newobj",
					"patching_rect": [
						320.0,
						1180.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "line~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-wetline",
					"maxclass": "newobj",
					"patching_rect": [
						420.0,
						1180.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "line~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pitchL",
					"maxclass": "newobj",
					"patching_rect": [
						520.0,
						1180.0,
						100.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						""
					],
					"text": "pitchshift~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pitchR",
					"maxclass": "newobj",
					"patching_rect": [
						640.0,
						1180.0,
						100.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						""
					],
					"text": "pitchshift~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-muldryL",
					"maxclass": "newobj",
					"patching_rect": [
						520.0,
						1220.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-mulwetL",
					"maxclass": "newobj",
					"patching_rect": [
						520.0,
						1250.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-addL",
					"maxclass": "newobj",
					"patching_rect": [
						600.0,
						1230.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "+~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-muldryR",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						1220.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-mulwetR",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						1250.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "*~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-addR",
					"maxclass": "newobj",
					"patching_rect": [
						760.0,
						1230.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "+~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-dryinit",
					"maxclass": "message",
					"patching_rect": [
						220.0,
						1220.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "1",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-wetinit",
					"maxclass": "message",
					"patching_rect": [
						220.0,
						1250.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "0",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-notein",
					"maxclass": "newobj",
					"patching_rect": [
						20.0,
						520.0,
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
						520.0,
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
						520.0,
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
					"id": "obj-sync",
					"maxclass": "newobj",
					"patching_rect": [
						180.0,
						560.0,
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
						290.0,
						560.0,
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
						380.0,
						560.0,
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
					"id": "obj-spbchange",
					"maxclass": "newobj",
					"patching_rect": [
						290.0,
						595.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"float"
					],
					"text": "speedlim 1000",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-spbpre",
					"maxclass": "newobj",
					"patching_rect": [
						390.0,
						595.0,
						140.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend samplesperbeat",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-srateconst",
					"maxclass": "newobj",
					"patching_rect": [
						160.0,
						630.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "sig~ 1000",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-mstosamps",
					"maxclass": "newobj",
					"patching_rect": [
						240.0,
						630.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"signal"
					],
					"text": "mstosamps~",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-srsnap",
					"maxclass": "newobj",
					"patching_rect": [
						330.0,
						630.0,
						90.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"float"
					],
					"text": "snapshot~ 500",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-srpre",
					"maxclass": "newobj",
					"patching_rect": [
						430.0,
						630.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend samplerate",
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
						760.0,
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
						760.0,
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
						760.0,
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
						760.0,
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
			},
			{
				"box": {
					"id": "obj-statepattr",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						560.0,
						320.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "pattr attrs_json @type symbol @thru 0 @autorestore 0",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-storedelay",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						600.0,
						60.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"bang"
					],
					"text": "delay 0",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-storemsg",
					"maxclass": "message",
					"patching_rect": [
						980.0,
						600.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "store 1",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pattrstorage",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						640.0,
						520.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "pattrstorage cuesampler_attrs @parameter_enable 1 @paraminitmode 1 @_parameter_initial_enable 1 @savemode 0 @autorestore 0",
					"fontname": "Arial Bold",
					"fontsize": 10.0,
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "CueSampler State",
							"parameter_shortname": "State",
							"parameter_type": 3,
							"parameter_linknames": 1
						}
					},
					"saved_object_attributes": {
						"client_rect": [
							100,
							100,
							500,
							600
						],
						"storage_rect": [
							200,
							200,
							800,
							500
						],
						"parameter_enable": 1
					},
					"varname": "cuesampler_attrs"
				}
			},
			{
				"box": {
					"id": "obj-ltdev",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						690.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"bang",
						"bang",
						""
					],
					"text": "live.thisdevice",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-loadbang-state",
					"maxclass": "newobj",
					"patching_rect": [
						1020.0,
						690.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"bang"
					],
					"text": "loadbang",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-recalldelay",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						720.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"bang"
					],
					"text": "delay 100",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-recallmsg",
					"maxclass": "message",
					"patching_rect": [
						980.0,
						720.0,
						60.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "recall 1",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-bangdelay",
					"maxclass": "newobj",
					"patching_rect": [
						1050.0,
						720.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"bang"
					],
					"text": "delay 200",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-bangmsg",
					"maxclass": "message",
					"patching_rect": [
						1130.0,
						720.0,
						40.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "bang",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-statepre",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						770.0,
						100.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend state",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-pcontrol",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						900.0,
						70.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "pcontrol",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-popsub",
					"maxclass": "newobj",
					"patching_rect": [
						1000.0,
						900.0,
						150.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"text": "p cuepop",
					"fontname": "Arial Bold",
					"fontsize": 10.0,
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
							40.0,
							40.0,
							1080.0,
							740.0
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
						"gridonopen": 0,
						"gridsize": [
							8.0,
							8.0
						],
						"gridsnaponopen": 0,
						"objectsnaponopen": 0,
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
						"devicewidth": 0.0,
						"description": "CueSampler detached window",
						"digest": "",
						"tags": "",
						"style": "",
						"subpatcher_template": "",
						"boxes": [
							{
								"box": {
									"id": "pop-title",
									"maxclass": "live.comment",
									"patching_rect": [
										16.0,
										10.0,
										760.0,
										18.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										16.0,
										10.0,
										760.0,
										18.0
									],
									"parameter_enable": 0,
									"text": "CueSampler - detached window",
									"fontsize": 12.0,
									"fontname": "Arial",
									"textcolor": [
										0.95,
										0.9,
										0.75,
										1.0
									],
									"textjustification": 0
								}
							},
							{
								"box": {
									"id": "pop-del",
									"maxclass": "textbutton",
									"patching_rect": [
										780.0,
										8.0,
										110.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										780.0,
										8.0,
										110.0,
										22.0
									],
									"text": "DELETE CUE",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.38,
										0.18,
										0.18,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "DELETE CUE",
									"annotation": "Delete the selected region and its pitch variants.",
									"hint": "Delete the selected region and its pitch variants."
								}
							},
							{
								"box": {
									"id": "pop-drop",
									"maxclass": "dropfile",
									"patching_rect": [
										16.0,
										38.0,
										968.0,
										288.0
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
									"ignoreclick": 1,
									"presentation": 1,
									"presentation_rect": [
										16,
										38,
										968,
										288
									],
									"annotation_name": "Waveform",
									"annotation": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Alt+double-click to delete; Ctrl+wheel to zoom.",
									"hint": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Alt+double-click to delete; Ctrl+wheel to zoom."
								}
							},
							{
								"box": {
									"id": "pop-wave",
									"maxclass": "jsui",
									"patching_rect": [
										16.0,
										38.0,
										968.0,
										288.0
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
										16,
										38,
										968,
										288
									],
									"annotation_name": "Waveform",
									"annotation": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Alt+double-click to delete; Ctrl+wheel to zoom.",
									"hint": "Drop a WAV with cue markers here. Click a region to play/select; double-click to add/split; drag an edge to move; Alt+double-click to delete; Ctrl+wheel to zoom."
								}
							},
							{
								"box": {
									"id": "pop-pos",
									"maxclass": "textedit",
									"patching_rect": [
										16.0,
										332.0,
										968.0,
										24.0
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
									"fontsize": 12.0,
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
										16,
										332,
										968,
										24
									]
								}
							},
							{
								"box": {
									"id": "pop-insplabel",
									"maxclass": "live.comment",
									"patching_rect": [
										16.0,
										364.0,
										86.0,
										18.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										16.0,
										364.0,
										86.0,
										18.0
									],
									"parameter_enable": 0,
									"text": "No cue selected",
									"fontsize": 11.0,
									"fontname": "Arial",
									"textcolor": [
										1.0,
										0.9,
										0.6,
										1.0
									],
									"textjustification": 0
								}
							},
							{
								"box": {
									"id": "pop-name",
									"maxclass": "textedit",
									"patching_rect": [
										106.0,
										363.0,
										330.0,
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
									"text": "",
									"keymode": 1,
									"outputmode": 1,
									"fontname": "Arial",
									"fontsize": 10.0,
									"wordwrap": 0,
									"autoscroll": 1,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.96,
										0.96,
										0.96,
										1.0
									],
									"rounded": 3.0,
									"presentation": 1,
									"presentation_rect": [
										106.0,
										363.0,
										330.0,
										22.0
									],
									"parameter_enable": 0,
									"annotation_name": "Region Name",
									"annotation": "Name of the selected region. Press SET NAME or Enter to rename.",
									"hint": "Name of the selected region. Press SET NAME or Enter to rename."
								}
							},
							{
								"box": {
									"id": "pop-setname",
									"maxclass": "textbutton",
									"patching_rect": [
										442.0,
										363.0,
										92.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										442.0,
										363.0,
										92.0,
										22.0
									],
									"text": "SET NAME",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "SET NAME",
									"annotation": "Rename selected region to the name in the field.",
									"hint": "Rename selected region to the name in the field."
								}
							},
							{
								"box": {
									"id": "pop-inspinfo",
									"maxclass": "live.comment",
									"patching_rect": [
										544.0,
										366.0,
										440.0,
										18.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										544.0,
										366.0,
										440.0,
										18.0
									],
									"parameter_enable": 0,
									"text": "",
									"fontsize": 10.0,
									"fontname": "Arial",
									"textjustification": 2,
									"textcolor": [
										0.72,
										0.78,
										0.85,
										1.0
									]
								}
							},
							{
								"box": {
									"id": "pop-lbl-mode",
									"maxclass": "live.comment",
									"patching_rect": [
										16.0,
										388.0,
										72.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										16.0,
										388.0,
										72.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "MODE",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-rev",
									"maxclass": "live.comment",
									"patching_rect": [
										98.0,
										388.0,
										36.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										98.0,
										388.0,
										36.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "REV",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-fadein",
									"maxclass": "live.comment",
									"patching_rect": [
										144.0,
										388.0,
										96.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										144.0,
										388.0,
										96.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "FADE IN",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-fadeout",
									"maxclass": "live.comment",
									"patching_rect": [
										250.0,
										388.0,
										96.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										250.0,
										388.0,
										96.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "FADE OUT",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-warp",
									"maxclass": "live.comment",
									"patching_rect": [
										356.0,
										388.0,
										44.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										356.0,
										388.0,
										44.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "WARP",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-beats",
									"maxclass": "live.comment",
									"patching_rect": [
										410.0,
										388.0,
										84.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										410.0,
										388.0,
										84.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "BEATS",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-gain",
									"maxclass": "live.comment",
									"patching_rect": [
										504.0,
										388.0,
										48.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										504.0,
										388.0,
										48.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "GAIN",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-pitch",
									"maxclass": "live.comment",
									"patching_rect": [
										600.0,
										388.0,
										96.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										600.0,
										388.0,
										96.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "PITCH",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-pitchalg",
									"maxclass": "live.comment",
									"patching_rect": [
										706.0,
										388.0,
										124.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										706.0,
										388.0,
										124.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "PITCH ALG",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-lbl-pitchqual",
									"maxclass": "live.comment",
									"patching_rect": [
										840.0,
										388.0,
										144.0,
										12.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										840.0,
										388.0,
										144.0,
										12.0
									],
									"parameter_enable": 0,
									"text": "QUALITY",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.58,
										0.6,
										0.64,
										1.0
									],
									"textjustification": 1
								}
							},
							{
								"box": {
									"id": "pop-mode-trig",
									"maxclass": "textbutton",
									"patching_rect": [
										16.0,
										404.0,
										72.0,
										21.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										16.0,
										404.0,
										72.0,
										21.0
									],
									"text": "TRIG",
									"fontname": "Arial Bold",
									"fontsize": 8.0,
									"rounded": 2.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.8,
										0.82,
										0.86,
										1.0
									],
									"texton": "TRIG",
									"textoncolor": [
										0.08,
										0.08,
										0.08,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.64,
										0.12,
										1.0
									],
									"usebgoncolor": 1,
									"mode": 1,
									"annotation_name": "TRIG",
									"annotation": "Trigger mode: play the whole region and ignore note-off.",
									"hint": "Trigger mode: play the whole region and ignore note-off."
								}
							},
							{
								"box": {
									"id": "pop-mode-gate",
									"maxclass": "textbutton",
									"patching_rect": [
										16.0,
										425.0,
										72.0,
										21.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										16.0,
										425.0,
										72.0,
										21.0
									],
									"text": "GATE",
									"fontname": "Arial Bold",
									"fontsize": 8.0,
									"rounded": 2.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.8,
										0.82,
										0.86,
										1.0
									],
									"texton": "GATE",
									"textoncolor": [
										0.08,
										0.08,
										0.08,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.64,
										0.12,
										1.0
									],
									"usebgoncolor": 1,
									"mode": 1,
									"annotation_name": "GATE",
									"annotation": "Gate mode: play while the pad is held; note-off fades out.",
									"hint": "Gate mode: play while the pad is held; note-off fades out."
								}
							},
							{
								"box": {
									"id": "pop-pitchmode-var",
									"maxclass": "textbutton",
									"patching_rect": [
										706.0,
										404.0,
										124.0,
										21.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										706.0,
										404.0,
										124.0,
										21.0
									],
									"text": "VARISPEED",
									"fontname": "Arial Bold",
									"fontsize": 8.0,
									"rounded": 2.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.8,
										0.82,
										0.86,
										1.0
									],
									"texton": "VARISPEED",
									"textoncolor": [
										0.08,
										0.08,
										0.08,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.64,
										0.12,
										1.0
									],
									"usebgoncolor": 1,
									"mode": 1,
									"annotation_name": "VARISPEED",
									"annotation": "Pitch algorithm: playback speed changes pitch and duration.",
									"hint": "Pitch algorithm: playback speed changes pitch and duration."
								}
							},
							{
								"box": {
									"id": "pop-pitchmode-shift",
									"maxclass": "textbutton",
									"patching_rect": [
										706.0,
										425.0,
										124.0,
										21.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										706.0,
										425.0,
										124.0,
										21.0
									],
									"text": "PITCHSHIFT~",
									"fontname": "Arial Bold",
									"fontsize": 8.0,
									"rounded": 2.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.8,
										0.82,
										0.86,
										1.0
									],
									"texton": "PITCHSHIFT~",
									"textoncolor": [
										0.08,
										0.08,
										0.08,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.64,
										0.12,
										1.0
									],
									"usebgoncolor": 1,
									"mode": 1,
									"annotation_name": "PITCHSHIFT~",
									"annotation": "Pitch algorithm: pitchshift~ shifts pitch and keeps duration.",
									"hint": "Pitch algorithm: pitchshift~ shifts pitch and keeps duration."
								}
							},
							{
								"box": {
									"id": "pop-reverse",
									"maxclass": "live.toggle",
									"patching_rect": [
										98.0,
										404.0,
										36.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"presentation": 1,
									"presentation_rect": [
										98.0,
										404.0,
										36.0,
										42.0
									],
									"parameter_enable": 0,
									"annotation_name": "REV",
									"annotation": "Reverse playback of the selected region.",
									"hint": "Reverse playback of the selected region."
								}
							},
							{
								"box": {
									"id": "pop-fadein",
									"maxclass": "number",
									"patching_rect": [
										144.0,
										404.0,
										96.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										"bang"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										144.0,
										404.0,
										96.0,
										42.0
									],
									"fontname": "Arial",
									"fontsize": 8.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"tricolor": [
										0.55,
										0.55,
										0.55,
										1.0
									],
									"annotation_name": "FADE IN",
									"annotation": "Fade-in time in ms (0-5000).",
									"hint": "Fade-in time in ms (0-5000)."
								}
							},
							{
								"box": {
									"id": "pop-fadeout",
									"maxclass": "number",
									"patching_rect": [
										250.0,
										404.0,
										96.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										"bang"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										250.0,
										404.0,
										96.0,
										42.0
									],
									"fontname": "Arial",
									"fontsize": 8.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"tricolor": [
										0.55,
										0.55,
										0.55,
										1.0
									],
									"annotation_name": "FADE OUT",
									"annotation": "Fade-out time in ms (0-5000); also Gate release time.",
									"hint": "Fade-out time in ms (0-5000); also Gate release time."
								}
							},
							{
								"box": {
									"id": "pop-warp",
									"maxclass": "live.toggle",
									"patching_rect": [
										356.0,
										404.0,
										44.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"presentation": 1,
									"presentation_rect": [
										356.0,
										404.0,
										44.0,
										42.0
									],
									"parameter_enable": 0,
									"annotation_name": "WARP",
									"annotation": "Warp selected region to fit BEATS at host tempo.",
									"hint": "Warp selected region to fit BEATS at host tempo."
								}
							},
							{
								"box": {
									"id": "pop-warpbeats",
									"maxclass": "number",
									"patching_rect": [
										410.0,
										404.0,
										84.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										"bang"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										410.0,
										404.0,
										84.0,
										42.0
									],
									"fontname": "Arial",
									"fontsize": 8.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"tricolor": [
										0.55,
										0.55,
										0.55,
										1.0
									],
									"annotation_name": "BEATS",
									"annotation": "Warp length in beats (0 = Warp off).",
									"hint": "Warp length in beats (0 = Warp off)."
								}
							},
							{
								"box": {
									"id": "pop-gain",
									"maxclass": "dial",
									"patching_rect": [
										507.0,
										404.0,
										42.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"float"
									],
									"parameter_enable": 0,
									"min": 0.0,
									"max": 2.0,
									"size": 256.0,
									"bgcolor": [
										0.2,
										0.2,
										0.22,
										1.0
									],
									"needlecolor": [
										1.0,
										0.85,
										0.4,
										1.0
									],
									"outlinecolor": [
										0.6,
										0.6,
										0.6,
										1.0
									],
									"presentation": 1,
									"presentation_rect": [
										507,
										404,
										42,
										42
									],
									"annotation_name": "GAIN",
									"annotation": "Device output gain (0-2).",
									"hint": "Device output gain (0-2)."
								}
							},
							{
								"box": {
									"id": "pop-pitch",
									"maxclass": "number",
									"patching_rect": [
										600.0,
										404.0,
										96.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										"bang"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										600.0,
										404.0,
										96.0,
										42.0
									],
									"fontname": "Arial",
									"fontsize": 8.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"tricolor": [
										0.55,
										0.55,
										0.55,
										1.0
									],
									"annotation_name": "PITCH",
									"annotation": "Pitch offset in semitones for the selected pitch variant (-48 to +48).",
									"hint": "Pitch offset in semitones for the selected pitch variant (-48 to +48)."
								}
							},
							{
								"box": {
									"id": "pop-pitchquality",
									"maxclass": "umenu",
									"patching_rect": [
										840.0,
										404.0,
										144.0,
										42.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"int",
										"",
										""
									],
									"items": [
										"BASIC",
										",",
										"GOOD",
										",",
										"BETTER",
										",",
										"BEST"
									],
									"parameter_enable": 0,
									"fontsize": 8.0,
									"bgcolor": [
										0.16,
										0.16,
										0.19,
										1.0
									],
									"textcolor": [
										0.96,
										0.96,
										0.96,
										1.0
									],
									"presentation": 1,
									"presentation_rect": [
										840,
										404,
										144,
										42
									],
									"annotation_name": "QUALITY",
									"annotation": "pitchshift~ quality: BASIC, GOOD, BETTER or BEST.",
									"hint": "pitchshift~ quality: BASIC, GOOD, BETTER or BEST."
								}
							},
							{
								"box": {
									"id": "pop-text",
									"maxclass": "textedit",
									"patching_rect": [
										16.0,
										470.0,
										610.0,
										174.0
									],
									"numinlets": 1,
									"numoutlets": 4,
									"outlettype": [
										"",
										"int",
										"",
										""
									],
									"text": "No cues loaded",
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
										16,
										470,
										610,
										174
									]
								}
							},
							{
								"box": {
									"id": "pop-ps-title",
									"maxclass": "live.comment",
									"patching_rect": [
										640.0,
										450.0,
										344.0,
										16.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										640.0,
										450.0,
										344.0,
										16.0
									],
									"parameter_enable": 0,
									"text": "PITCH PADS (selected cue)",
									"fontsize": 9.0,
									"fontname": "Arial",
									"textcolor": [
										0.72,
										0.78,
										0.85,
										1.0
									],
									"textjustification": 0
								}
							},
							{
								"box": {
									"id": "pop-ps-prev",
									"maxclass": "textbutton",
									"patching_rect": [
										640.0,
										470.0,
										28.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										640.0,
										470.0,
										28.0,
										24.0
									],
									"text": "<",
									"fontname": "Arial Bold",
									"fontsize": 10.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "Previous Variant",
									"annotation": "Select the previous pitch variant of the region.",
									"hint": "Select the previous pitch variant of the region."
								}
							},
							{
								"box": {
									"id": "pop-ps-info",
									"maxclass": "textedit",
									"patching_rect": [
										672.0,
										470.0,
										136.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 4,
									"outlettype": [
										"",
										"int",
										"",
										""
									],
									"text": "P1/1",
									"readonly": 1,
									"fontname": "Consolas",
									"fontsize": 10.0,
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
										672,
										470,
										136,
										24
									],
									"parameter_enable": 0,
									"annotation_name": "Variant",
									"annotation": "Selected pitch variant: variant index, pad note and pitch offset.",
									"hint": "Selected pitch variant: variant index, pad note and pitch offset."
								}
							},
							{
								"box": {
									"id": "pop-ps-next",
									"maxclass": "textbutton",
									"patching_rect": [
										812.0,
										470.0,
										28.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										812.0,
										470.0,
										28.0,
										24.0
									],
									"text": ">",
									"fontname": "Arial Bold",
									"fontsize": 10.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "Next Variant",
									"annotation": "Select the next pitch variant of the region.",
									"hint": "Select the next pitch variant of the region."
								}
							},
							{
								"box": {
									"id": "pop-ps-add",
									"maxclass": "textbutton",
									"patching_rect": [
										846.0,
										470.0,
										66.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										846.0,
										470.0,
										66.0,
										24.0
									],
									"text": "+ PITCH",
									"fontname": "Arial Bold",
									"fontsize": 8.5,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "+ PITCH",
									"annotation": "Add a pitch variant to the selected region (max 12).",
									"hint": "Add a pitch variant to the selected region (max 12)."
								}
							},
							{
								"box": {
									"id": "pop-ps-del",
									"maxclass": "textbutton",
									"patching_rect": [
										916.0,
										470.0,
										60.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										916.0,
										470.0,
										60.0,
										24.0
									],
									"text": "REMOVE",
									"fontname": "Arial Bold",
									"fontsize": 8.0,
									"rounded": 4.0,
									"bgcolor": [
										0.38,
										0.18,
										0.18,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "REMOVE",
									"annotation": "Remove the selected pitch variant from the region.",
									"hint": "Remove the selected pitch variant from the region."
								}
							},
							{
								"box": {
									"id": "pop-ps-m12",
									"maxclass": "textbutton",
									"patching_rect": [
										640.0,
										502.0,
										54.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										640.0,
										502.0,
										54.0,
										24.0
									],
									"text": "-12",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "-12",
									"annotation": "Lower the selected pitch variant by 12 semitones.",
									"hint": "Lower the selected pitch variant by 12 semitones."
								}
							},
							{
								"box": {
									"id": "pop-ps-m1",
									"maxclass": "textbutton",
									"patching_rect": [
										698.0,
										502.0,
										54.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										698.0,
										502.0,
										54.0,
										24.0
									],
									"text": "-1",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "-1",
									"annotation": "Lower the selected pitch variant by 1 semitone.",
									"hint": "Lower the selected pitch variant by 1 semitone."
								}
							},
							{
								"box": {
									"id": "pop-ps-p1",
									"maxclass": "textbutton",
									"patching_rect": [
										756.0,
										502.0,
										54.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										756.0,
										502.0,
										54.0,
										24.0
									],
									"text": "+1",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "+1",
									"annotation": "Raise the selected pitch variant by 1 semitone.",
									"hint": "Raise the selected pitch variant by 1 semitone."
								}
							},
							{
								"box": {
									"id": "pop-ps-p12",
									"maxclass": "textbutton",
									"patching_rect": [
										814.0,
										502.0,
										54.0,
										24.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"",
										"",
										"int"
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										814.0,
										502.0,
										54.0,
										24.0
									],
									"text": "+12",
									"fontname": "Arial Bold",
									"fontsize": 9.0,
									"rounded": 4.0,
									"bgcolor": [
										0.22,
										0.24,
										0.28,
										1.0
									],
									"textcolor": [
										0.95,
										0.95,
										0.95,
										1.0
									],
									"annotation_name": "+12",
									"annotation": "Raise the selected pitch variant by 12 semitones.",
									"hint": "Raise the selected pitch variant by 12 semitones."
								}
							},
							{
								"box": {
									"id": "pop-ps-vinfo",
									"maxclass": "textedit",
									"patching_rect": [
										640.0,
										530.0,
										336.0,
										18.0
									],
									"numinlets": 1,
									"numoutlets": 4,
									"outlettype": [
										"",
										"int",
										"",
										""
									],
									"text": "var keys: -",
									"readonly": 1,
									"fontname": "Consolas",
									"fontsize": 9.0,
									"wordwrap": 0,
									"autoscroll": 1,
									"bgcolor": [
										0.1,
										0.1,
										0.12,
										1.0
									],
									"textcolor": [
										0.72,
										0.8,
										0.9,
										1.0
									],
									"rounded": 3.0,
									"presentation": 1,
									"presentation_rect": [
										640,
										530,
										336,
										18
									],
									"parameter_enable": 0,
									"annotation_name": "Variant Keys",
									"annotation": "MIDI variant keys and region pad notes available for this file.",
									"hint": "MIDI variant keys and region pad notes available for this file."
								}
							},
							{
								"box": {
									"id": "pop-ps-hint",
									"maxclass": "live.comment",
									"patching_rect": [
										640.0,
										552.0,
										336.0,
										86.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										640.0,
										552.0,
										336.0,
										86.0
									],
									"parameter_enable": 0,
									"text": "Hold variant key + press region pad. No modifier = variant 1.\nMIDI variant keys = octave above region pads (see line above).\nNumpad: 1..9, 0=10, .=11, +=12 (NumLock on; device/POP-OUT focus).\nVariant keys alone never play; releasing them never stops a note.\nPITCH st edits the selected variant. ADD/REMOVE/+/- edit the list.\nPads stay at C3 + region index; adding variants never shifts pads.",
									"fontsize": 8.0,
									"fontname": "Arial",
									"textcolor": [
										0.72,
										0.75,
										0.8,
										1.0
									],
									"textjustification": 0
								}
							},
							{
								"box": {
									"id": "pop-inlet",
									"maxclass": "inlet",
									"patching_rect": [
										20.0,
										700.0,
										15.0,
										15.0
									],
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									]
								}
							},
							{
								"box": {
									"id": "pop-thispatcher",
									"maxclass": "newobj",
									"patching_rect": [
										760.0,
										700.0,
										100.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "thispatcher",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-winsetup",
									"maxclass": "message",
									"patching_rect": [
										420.0,
										700.0,
										520.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "window flags float grow zoom, window size 120 120 1120 780, window exec, presentation 1, front",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-setup",
									"maxclass": "newobj",
									"patching_rect": [
										380.0,
										740.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0popsetup",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setupdelay",
									"maxclass": "newobj",
									"patching_rect": [
										530.0,
										740.0,
										70.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"bang"
									],
									"text": "delay 60",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-ui",
									"maxclass": "newobj",
									"patching_rect": [
										40.0,
										820.0,
										110.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0ui",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-status",
									"maxclass": "newobj",
									"patching_rect": [
										160.0,
										820.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0status",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-wave",
									"maxclass": "newobj",
									"patching_rect": [
										300.0,
										820.0,
										120.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0wave",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-insp",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
										820.0,
										120.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0insp",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-rcv-gainui",
									"maxclass": "newobj",
									"patching_rect": [
										560.0,
										820.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "receive #0gainui",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-insproute",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
										860.0,
										660.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 16,
									"outlettype": [
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										"",
										""
									],
									"text": "route mode reverse pitch fadein fadeout warp warpbeats title name info pitchmode pitchquality slotinfo variantinfo nameclear",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-reverse",
									"maxclass": "newobj",
									"patching_rect": [
										492.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-pitch",
									"maxclass": "newobj",
									"patching_rect": [
										554.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-fadein",
									"maxclass": "newobj",
									"patching_rect": [
										616.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-fadeout",
									"maxclass": "newobj",
									"patching_rect": [
										678.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-warp",
									"maxclass": "newobj",
									"patching_rect": [
										740.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-warpbeats",
									"maxclass": "newobj",
									"patching_rect": [
										802.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-title",
									"maxclass": "newobj",
									"patching_rect": [
										864.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-name",
									"maxclass": "newobj",
									"patching_rect": [
										926.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-info",
									"maxclass": "newobj",
									"patching_rect": [
										988.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-pitchquality",
									"maxclass": "newobj",
									"patching_rect": [
										1112.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-slotinfo",
									"maxclass": "newobj",
									"patching_rect": [
										1174.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-variantinfo",
									"maxclass": "newobj",
									"patching_rect": [
										1236.0,
										900.0,
										64.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-nameclear",
									"maxclass": "message",
									"patching_rect": [
										430.0,
										1110.0,
										70.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "clear",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-route-text",
									"maxclass": "newobj",
									"patching_rect": [
										100.0,
										1140.0,
										90.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"text": "route text",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-prep-rename",
									"maxclass": "newobj",
									"patching_rect": [
										210.0,
										1140.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend rename",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-prep-gain",
									"maxclass": "newobj",
									"patching_rect": [
										560.0,
										940.0,
										80.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend set",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-prep-pitchquality",
									"maxclass": "newobj",
									"patching_rect": [
										760.0,
										1140.0,
										150.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setpitchquality",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-reverse",
									"maxclass": "newobj",
									"patching_rect": [
										16.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue reverse",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-pitch",
									"maxclass": "newobj",
									"patching_rect": [
										146.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue pitch",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-fadein",
									"maxclass": "newobj",
									"patching_rect": [
										276.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue fadein",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-fadeout",
									"maxclass": "newobj",
									"patching_rect": [
										406.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue fadeout",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-warp",
									"maxclass": "newobj",
									"patching_rect": [
										536.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue warp",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-setcue-warpbeats",
									"maxclass": "newobj",
									"patching_rect": [
										666.0,
										980.0,
										126.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend setcue warpbeats",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-snd-setcue",
									"maxclass": "newobj",
									"patching_rect": [
										16.0,
										1020.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "send #0setcue",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-snd-waveev",
									"maxclass": "newobj",
									"patching_rect": [
										160.0,
										1020.0,
										150.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "send #0waveevents",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-del",
									"maxclass": "message",
									"patching_rect": [
										320.0,
										1060.0,
										110.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "delselected",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-snd-popgain",
									"maxclass": "newobj",
									"patching_rect": [
										320.0,
										1020.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "send #0popgain",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-snd-drop",
									"maxclass": "newobj",
									"patching_rect": [
										460.0,
										1020.0,
										120.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "send #0drop",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-slotprev",
									"maxclass": "message",
									"patching_rect": [
										40.0,
										1180.0,
										100.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "slotstep -1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-slotnext",
									"maxclass": "message",
									"patching_rect": [
										150.0,
										1180.0,
										100.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "slotstep 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-addpitch",
									"maxclass": "message",
									"patching_rect": [
										260.0,
										1180.0,
										90.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "addpitch",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-removepitch",
									"maxclass": "message",
									"patching_rect": [
										360.0,
										1180.0,
										100.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "removepitch",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-adjm12",
									"maxclass": "message",
									"patching_rect": [
										470.0,
										1180.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "adjustpitch -12",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-adjm1",
									"maxclass": "message",
									"patching_rect": [
										600.0,
										1180.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "adjustpitch -1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-adjp1",
									"maxclass": "message",
									"patching_rect": [
										730.0,
										1180.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "adjustpitch 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-adjp12",
									"maxclass": "message",
									"patching_rect": [
										860.0,
										1180.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "adjustpitch 12",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-sel-mode",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
										1240.0,
										70.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"bang",
										"bang",
										"bang"
									],
									"text": "sel 0 1",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode-trig-on",
									"maxclass": "message",
									"patching_rect": [
										510.0,
										1240.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode-trig-off",
									"maxclass": "message",
									"patching_rect": [
										510.0,
										1270.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode-gate-on",
									"maxclass": "message",
									"patching_rect": [
										580.0,
										1240.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode-gate-off",
									"maxclass": "message",
									"patching_rect": [
										580.0,
										1270.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-tb-mode-trig",
									"maxclass": "newobj",
									"patching_rect": [
										650.0,
										1240.0,
										44.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"bang"
									],
									"text": "t b",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-tb-mode-gate",
									"maxclass": "newobj",
									"patching_rect": [
										650.0,
										1270.0,
										44.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"bang"
									],
									"text": "t b",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode0",
									"maxclass": "message",
									"patching_rect": [
										710.0,
										1240.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "setcue mode 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-mode1",
									"maxclass": "message",
									"patching_rect": [
										710.0,
										1270.0,
										120.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "setcue mode 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-sel-pitchmode",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
										1300.0,
										70.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 3,
									"outlettype": [
										"bang",
										"bang",
										"bang"
									],
									"text": "sel 0 1",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitch-var-on",
									"maxclass": "message",
									"patching_rect": [
										510.0,
										1300.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitch-var-off",
									"maxclass": "message",
									"patching_rect": [
										510.0,
										1330.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitch-shift-on",
									"maxclass": "message",
									"patching_rect": [
										580.0,
										1300.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitch-shift-off",
									"maxclass": "message",
									"patching_rect": [
										580.0,
										1330.0,
										64.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "set 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-tb-pitch-var",
									"maxclass": "newobj",
									"patching_rect": [
										650.0,
										1300.0,
										44.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"bang"
									],
									"text": "t b",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-tb-pitch-shift",
									"maxclass": "newobj",
									"patching_rect": [
										650.0,
										1330.0,
										44.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										"bang"
									],
									"text": "t b",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitchmode0",
									"maxclass": "message",
									"patching_rect": [
										710.0,
										1300.0,
										140.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "setpitchmode 0",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-msg-pitchmode1",
									"maxclass": "message",
									"patching_rect": [
										710.0,
										1330.0,
										140.0,
										22.0
									],
									"numinlets": 2,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "setpitchmode 1",
									"fontname": "Arial",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-key",
									"maxclass": "newobj",
									"patching_rect": [
										40.0,
										1240.0,
										50.0,
										22.0
									],
									"numinlets": 0,
									"numoutlets": 4,
									"outlettype": [
										"int",
										"int",
										"int",
										"int"
									],
									"text": "key",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-keyup",
									"maxclass": "newobj",
									"patching_rect": [
										100.0,
										1240.0,
										50.0,
										22.0
									],
									"numinlets": 0,
									"numoutlets": 4,
									"outlettype": [
										"int",
										"int",
										"int",
										"int"
									],
									"text": "keyup",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-prep-keydown",
									"maxclass": "newobj",
									"patching_rect": [
										160.0,
										1240.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend keydown",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-prep-keyup",
									"maxclass": "newobj",
									"patching_rect": [
										300.0,
										1240.0,
										130.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"text": "prepend keyup",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-ps-panel",
									"maxclass": "panel",
									"patching_rect": [
										632.0,
										448.0,
										352.0,
										202.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"mode": 0,
									"bgcolor": [
										0.18,
										0.18,
										0.21,
										1.0
									],
									"presentation": 1,
									"presentation_rect": [
										632.0,
										448.0,
										352.0,
										202.0
									]
								}
							},
							{
								"box": {
									"id": "pop-panel",
									"maxclass": "panel",
									"patching_rect": [
										0.0,
										0.0,
										1000.0,
										660.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"mode": 0,
									"bgcolor": [
										0.13,
										0.13,
										0.14,
										1.0
									],
									"presentation": 1,
									"presentation_rect": [
										0.0,
										0.0,
										1000.0,
										660.0
									]
								}
							}
						],
						"lines": [
							{
								"patchline": {
									"source": [
										"pop-rcv-setup",
										0
									],
									"destination": [
										"pop-setupdelay",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setupdelay",
										0
									],
									"destination": [
										"pop-winsetup",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-winsetup",
										0
									],
									"destination": [
										"pop-thispatcher",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-rcv-ui",
										0
									],
									"destination": [
										"pop-text",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-rcv-status",
										0
									],
									"destination": [
										"pop-pos",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-rcv-wave",
										0
									],
									"destination": [
										"pop-wave",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-rcv-insp",
										0
									],
									"destination": [
										"pop-insproute",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-rcv-gainui",
										0
									],
									"destination": [
										"pop-prep-gain",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-prep-gain",
										0
									],
									"destination": [
										"pop-gain",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										1
									],
									"destination": [
										"pop-set-reverse",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-reverse",
										0
									],
									"destination": [
										"pop-reverse",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										2
									],
									"destination": [
										"pop-set-pitch",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-pitch",
										0
									],
									"destination": [
										"pop-pitch",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										3
									],
									"destination": [
										"pop-set-fadein",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-fadein",
										0
									],
									"destination": [
										"pop-fadein",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										4
									],
									"destination": [
										"pop-set-fadeout",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-fadeout",
										0
									],
									"destination": [
										"pop-fadeout",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										5
									],
									"destination": [
										"pop-set-warp",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-warp",
										0
									],
									"destination": [
										"pop-warp",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										6
									],
									"destination": [
										"pop-set-warpbeats",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-warpbeats",
										0
									],
									"destination": [
										"pop-warpbeats",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										7
									],
									"destination": [
										"pop-set-title",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-title",
										0
									],
									"destination": [
										"pop-insplabel",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										8
									],
									"destination": [
										"pop-set-name",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-name",
										0
									],
									"destination": [
										"pop-name",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										9
									],
									"destination": [
										"pop-set-info",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-info",
										0
									],
									"destination": [
										"pop-inspinfo",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										11
									],
									"destination": [
										"pop-set-pitchquality",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-pitchquality",
										0
									],
									"destination": [
										"pop-pitchquality",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										12
									],
									"destination": [
										"pop-set-slotinfo",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-slotinfo",
										0
									],
									"destination": [
										"pop-ps-info",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										13
									],
									"destination": [
										"pop-set-variantinfo",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-set-variantinfo",
										0
									],
									"destination": [
										"pop-ps-vinfo",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										0
									],
									"destination": [
										"pop-sel-mode",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-mode",
										0
									],
									"destination": [
										"pop-msg-mode-trig-on",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-mode",
										0
									],
									"destination": [
										"pop-msg-mode-gate-off",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-mode",
										1
									],
									"destination": [
										"pop-msg-mode-trig-off",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-mode",
										1
									],
									"destination": [
										"pop-msg-mode-gate-on",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode-trig-on",
										0
									],
									"destination": [
										"pop-mode-trig",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode-trig-off",
										0
									],
									"destination": [
										"pop-mode-trig",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode-gate-on",
										0
									],
									"destination": [
										"pop-mode-gate",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode-gate-off",
										0
									],
									"destination": [
										"pop-mode-gate",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-mode-trig",
										0
									],
									"destination": [
										"pop-tb-mode-trig",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-mode-gate",
										0
									],
									"destination": [
										"pop-tb-mode-gate",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-tb-mode-trig",
										0
									],
									"destination": [
										"pop-msg-mode0",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-tb-mode-gate",
										0
									],
									"destination": [
										"pop-msg-mode1",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode0",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-mode1",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										10
									],
									"destination": [
										"pop-sel-pitchmode",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-pitchmode",
										0
									],
									"destination": [
										"pop-msg-pitch-var-on",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-pitchmode",
										0
									],
									"destination": [
										"pop-msg-pitch-shift-off",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-pitchmode",
										1
									],
									"destination": [
										"pop-msg-pitch-var-off",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-sel-pitchmode",
										1
									],
									"destination": [
										"pop-msg-pitch-shift-on",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitch-var-on",
										0
									],
									"destination": [
										"pop-pitchmode-var",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitch-var-off",
										0
									],
									"destination": [
										"pop-pitchmode-var",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitch-shift-on",
										0
									],
									"destination": [
										"pop-pitchmode-shift",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitch-shift-off",
										0
									],
									"destination": [
										"pop-pitchmode-shift",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-pitchmode-var",
										0
									],
									"destination": [
										"pop-tb-pitch-var",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-pitchmode-shift",
										0
									],
									"destination": [
										"pop-tb-pitch-shift",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-tb-pitch-var",
										0
									],
									"destination": [
										"pop-msg-pitchmode0",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-tb-pitch-shift",
										0
									],
									"destination": [
										"pop-msg-pitchmode1",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitchmode0",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-pitchmode1",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-insproute",
										14
									],
									"destination": [
										"pop-msg-nameclear",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-nameclear",
										0
									],
									"destination": [
										"pop-name",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setname",
										0
									],
									"destination": [
										"pop-name",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-name",
										0
									],
									"destination": [
										"pop-route-text",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-route-text",
										0
									],
									"destination": [
										"pop-prep-rename",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-route-text",
										1
									],
									"destination": [
										"pop-prep-rename",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-prep-rename",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-pitchquality",
										0
									],
									"destination": [
										"pop-prep-pitchquality",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-prep-pitchquality",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-reverse",
										0
									],
									"destination": [
										"pop-setcue-reverse",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-reverse",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-pitch",
										0
									],
									"destination": [
										"pop-setcue-pitch",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-pitch",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-fadein",
										0
									],
									"destination": [
										"pop-setcue-fadein",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-fadein",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-fadeout",
										0
									],
									"destination": [
										"pop-setcue-fadeout",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-fadeout",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-warp",
										0
									],
									"destination": [
										"pop-setcue-warp",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-warp",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-warpbeats",
										0
									],
									"destination": [
										"pop-setcue-warpbeats",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-setcue-warpbeats",
										0
									],
									"destination": [
										"pop-snd-setcue",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-wave",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-gain",
										0
									],
									"destination": [
										"pop-snd-popgain",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-drop",
										0
									],
									"destination": [
										"pop-snd-drop",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-del",
										0
									],
									"destination": [
										"pop-msg-del",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-del",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-prev",
										0
									],
									"destination": [
										"pop-msg-slotprev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-next",
										0
									],
									"destination": [
										"pop-msg-slotnext",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-add",
										0
									],
									"destination": [
										"pop-msg-addpitch",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-del",
										0
									],
									"destination": [
										"pop-msg-removepitch",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-m12",
										0
									],
									"destination": [
										"pop-msg-adjm12",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-m1",
										0
									],
									"destination": [
										"pop-msg-adjm1",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-p1",
										0
									],
									"destination": [
										"pop-msg-adjp1",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-ps-p12",
										0
									],
									"destination": [
										"pop-msg-adjp12",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-slotprev",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-slotnext",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-addpitch",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-removepitch",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-adjm12",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-adjm1",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-adjp1",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-msg-adjp12",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-key",
										0
									],
									"destination": [
										"pop-prep-keydown",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-prep-keydown",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-keyup",
										0
									],
									"destination": [
										"pop-prep-keyup",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"pop-prep-keyup",
										0
									],
									"destination": [
										"pop-snd-waveev",
										0
									]
								}
							}
						]
					}
				}
			},
			{
				"box": {
					"id": "obj-msg-open",
					"maxclass": "message",
					"patching_rect": [
						900.0,
						940.0,
						50.0,
						22.0
					],
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "open",
					"fontname": "Arial",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-popsetup",
					"maxclass": "newobj",
					"patching_rect": [
						900.0,
						1000.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0popsetup",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-ui",
					"maxclass": "newobj",
					"patching_rect": [
						500.0,
						880.0,
						100.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0ui",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-wave",
					"maxclass": "newobj",
					"patching_rect": [
						510.0,
						910.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0wave",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-status",
					"maxclass": "newobj",
					"patching_rect": [
						530.0,
						940.0,
						120.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0status",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-insp",
					"maxclass": "newobj",
					"patching_rect": [
						560.0,
						970.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0insp",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-rcv-waveev",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						880.0,
						150.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "receive #0waveevents",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-rcv-drop",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						910.0,
						120.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "receive #0drop",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-rcv-setcue",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						940.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "receive #0setcue",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-rcv-popgain",
					"maxclass": "newobj",
					"patching_rect": [
						680.0,
						970.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "receive #0popgain",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-prep-gain",
					"maxclass": "newobj",
					"patching_rect": [
						830.0,
						970.0,
						80.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend set",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-snd-gainui",
					"maxclass": "newobj",
					"patching_rect": [
						510.0,
						1000.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "send #0gainui",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"source": [
						"obj-insproute",
						0
					],
					"destination": [
						"obj-set-mode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-mode",
						0
					],
					"destination": [
						"obj-mode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						1
					],
					"destination": [
						"obj-set-reverse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-reverse",
						0
					],
					"destination": [
						"obj-reverse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						2
					],
					"destination": [
						"obj-set-pitch",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-pitch",
						0
					],
					"destination": [
						"obj-pitch",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						3
					],
					"destination": [
						"obj-set-fadein",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-fadein",
						0
					],
					"destination": [
						"obj-fadein",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						4
					],
					"destination": [
						"obj-set-fadeout",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-fadeout",
						0
					],
					"destination": [
						"obj-fadeout",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						5
					],
					"destination": [
						"obj-set-warp",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-warp",
						0
					],
					"destination": [
						"obj-warp",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						6
					],
					"destination": [
						"obj-set-warpbeats",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-warpbeats",
						0
					],
					"destination": [
						"obj-warpbeats",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						7
					],
					"destination": [
						"obj-set-name",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-name",
						0
					],
					"destination": [
						"obj-name",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						8
					],
					"destination": [
						"obj-set-pitchmode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-pitchmode",
						0
					],
					"destination": [
						"obj-pitchmode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						9
					],
					"destination": [
						"obj-set-pitchquality",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-set-pitchquality",
						0
					],
					"destination": [
						"obj-pitchquality",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						12
					],
					"destination": [
						"obj-msg-nameclear",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-msg-nameclear",
						0
					],
					"destination": [
						"obj-name",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-btn-setname",
						0
					],
					"destination": [
						"obj-name",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-name",
						0
					],
					"destination": [
						"obj-route-text",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route-text",
						0
					],
					"destination": [
						"obj-prep-rename",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route-text",
						1
					],
					"destination": [
						"obj-prep-rename",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-rename",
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
						"obj-key",
						0
					],
					"destination": [
						"obj-prep-keydown",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-keydown",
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
						"obj-keyup",
						0
					],
					"destination": [
						"obj-prep-keyup",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-keyup",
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
						"obj-mode",
						0
					],
					"destination": [
						"obj-setcue-mode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-mode",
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
						"obj-reverse",
						0
					],
					"destination": [
						"obj-setcue-reverse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-reverse",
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
						"obj-pitch",
						0
					],
					"destination": [
						"obj-setcue-pitch",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-pitch",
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
						"obj-fadein",
						0
					],
					"destination": [
						"obj-setcue-fadein",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-fadein",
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
						"obj-fadeout",
						0
					],
					"destination": [
						"obj-setcue-fadeout",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-fadeout",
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
						"obj-warp",
						0
					],
					"destination": [
						"obj-setcue-warp",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-warp",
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
						"obj-warpbeats",
						0
					],
					"destination": [
						"obj-setcue-warpbeats",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-setcue-warpbeats",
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
						"obj-pitchmode",
						0
					],
					"destination": [
						"obj-prep-pitchmode",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-pitchmode",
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
						"obj-pitchquality",
						0
					],
					"destination": [
						"obj-prep-pitchquality",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-pitchquality",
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
						"obj-btn-del",
						0
					],
					"destination": [
						"obj-msg-delsel",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-msg-delsel",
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
						1
					],
					"destination": [
						"obj-groove",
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
						"obj-sigrate",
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
						"obj-envline",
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
						"obj-buffer",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						5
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
						6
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
						"obj-route",
						7
					],
					"destination": [
						"obj-insproute",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						9
					],
					"destination": [
						"obj-dsproute",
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
						"obj-sigrate",
						0
					],
					"destination": [
						"obj-groove",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang",
						0
					],
					"destination": [
						"obj-env0",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang",
						0
					],
					"destination": [
						"obj-gain1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-env0",
						0
					],
					"destination": [
						"obj-envline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gain1",
						0
					],
					"destination": [
						"obj-gainline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-envline",
						0
					],
					"destination": [
						"obj-envgain",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gainline",
						0
					],
					"destination": [
						"obj-envgain",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gain",
						0
					],
					"destination": [
						"obj-gainline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-envgain",
						0
					],
					"destination": [
						"obj-mulL",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-envgain",
						0
					],
					"destination": [
						"obj-mulR",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-mulL",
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
						"obj-mulR",
						0
					],
					"destination": [
						"obj-plugout",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dsproute",
						0
					],
					"destination": [
						"obj-pitchsig",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dsproute",
						1
					],
					"destination": [
						"obj-dryline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dsproute",
						2
					],
					"destination": [
						"obj-wetline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dsproute",
						3
					],
					"destination": [
						"obj-qualpre",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-qualpre",
						0
					],
					"destination": [
						"obj-pitchL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-qualpre",
						0
					],
					"destination": [
						"obj-pitchR",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang",
						0
					],
					"destination": [
						"obj-dryinit",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang",
						0
					],
					"destination": [
						"obj-wetinit",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dryinit",
						0
					],
					"destination": [
						"obj-dryline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-wetinit",
						0
					],
					"destination": [
						"obj-wetline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pitchsig",
						0
					],
					"destination": [
						"obj-pitchL",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pitchsig",
						0
					],
					"destination": [
						"obj-pitchR",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-groove",
						0
					],
					"destination": [
						"obj-muldryL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-groove",
						1
					],
					"destination": [
						"obj-muldryR",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-groove",
						0
					],
					"destination": [
						"obj-pitchL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-groove",
						1
					],
					"destination": [
						"obj-pitchR",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pitchL",
						0
					],
					"destination": [
						"obj-mulwetL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pitchR",
						0
					],
					"destination": [
						"obj-mulwetR",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dryline",
						0
					],
					"destination": [
						"obj-muldryL",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-dryline",
						0
					],
					"destination": [
						"obj-muldryR",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-wetline",
						0
					],
					"destination": [
						"obj-mulwetL",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-wetline",
						0
					],
					"destination": [
						"obj-mulwetR",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-muldryL",
						0
					],
					"destination": [
						"obj-addL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-mulwetL",
						0
					],
					"destination": [
						"obj-addL",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-muldryR",
						0
					],
					"destination": [
						"obj-addR",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-mulwetR",
						0
					],
					"destination": [
						"obj-addR",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-addL",
						0
					],
					"destination": [
						"obj-mulL",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-addR",
						0
					],
					"destination": [
						"obj-mulR",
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
						"obj-sync",
						5
					],
					"destination": [
						"obj-spbchange",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-spbchange",
						0
					],
					"destination": [
						"obj-spbpre",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-spbpre",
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
						"obj-srateconst",
						0
					],
					"destination": [
						"obj-mstosamps",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-mstosamps",
						0
					],
					"destination": [
						"obj-srsnap",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-srsnap",
						0
					],
					"destination": [
						"obj-srpre",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-srpre",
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
						"obj-route",
						8
					],
					"destination": [
						"obj-statepattr",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						8
					],
					"destination": [
						"obj-storedelay",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-storedelay",
						0
					],
					"destination": [
						"obj-storemsg",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-storemsg",
						0
					],
					"destination": [
						"obj-pattrstorage",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-ltdev",
						0
					],
					"destination": [
						"obj-recalldelay",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang-state",
						0
					],
					"destination": [
						"obj-recalldelay",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-recalldelay",
						0
					],
					"destination": [
						"obj-recallmsg",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-recallmsg",
						0
					],
					"destination": [
						"obj-pattrstorage",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-ltdev",
						0
					],
					"destination": [
						"obj-bangdelay",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-loadbang-state",
						0
					],
					"destination": [
						"obj-bangdelay",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-bangdelay",
						0
					],
					"destination": [
						"obj-bangmsg",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-bangmsg",
						0
					],
					"destination": [
						"obj-statepattr",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-statepattr",
						0
					],
					"destination": [
						"obj-statepre",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-statepre",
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
						"obj-btn-pop",
						0
					],
					"destination": [
						"obj-msg-open",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-btn-pop",
						0
					],
					"destination": [
						"obj-snd-popsetup",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-msg-open",
						0
					],
					"destination": [
						"obj-pcontrol",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-pcontrol",
						0
					],
					"destination": [
						"obj-popsub",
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
						"obj-snd-ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						5
					],
					"destination": [
						"obj-snd-wave",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						6
					],
					"destination": [
						"obj-snd-status",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-route",
						7
					],
					"destination": [
						"obj-snd-insp",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-rcv-waveev",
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
						"obj-rcv-drop",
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
						"obj-rcv-setcue",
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
						"obj-rcv-popgain",
						0
					],
					"destination": [
						"obj-gainline",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-rcv-popgain",
						0
					],
					"destination": [
						"obj-prep-gain",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-prep-gain",
						0
					],
					"destination": [
						"obj-gain",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gain",
						0
					],
					"destination": [
						"obj-snd-gainui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gain1",
						0
					],
					"destination": [
						"obj-snd-gainui",
						0
					]
				}
			}
		],
		"parameters": {
			"obj-mode": [
				"Mode",
				"Cue Mode",
				0
			],
			"obj-reverse": [
				"Reverse",
				"Cue Reverse",
				0
			],
			"obj-pitch": [
				"Pitch",
				"Cue Pitch",
				0
			],
			"obj-fadein": [
				"Fade In",
				"Cue Fade In",
				0
			],
			"obj-fadeout": [
				"Fade Out",
				"Cue Fade Out",
				0
			],
			"obj-warp": [
				"Warp",
				"Cue Warp",
				0
			],
			"obj-warpbeats": [
				"Warp Beats",
				"Cue Warp Beats",
				0
			],
			"obj-gain": [
				"Gain",
				"Gain",
				0
			],
			"obj-pitchmode": [
				"Pitch Algorithm",
				"Pitch Algorithm",
				0
			],
			"obj-pitchquality": [
				"Pitch Quality",
				"Pitch Quality",
				0
			]
		},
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