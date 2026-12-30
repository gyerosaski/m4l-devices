{
	"patcher": {
		"fileversion": 1,
		"appversion": {
			"major": 9,
			"minor": 1,
			"revision": 5,
			"architecture": "x64",
			"modernui": 1
		},
		"rect": [
			40.0,
			60.0,
			1120.0,
			560.0
		],
		"openrect": [
			0.0,
			0.0,
			0.0,
			169.0
		],
		"bglocked": 0,
		"openinpresentation": 1,
		"default_fontsize": 10.0,
		"default_fontface": 0,
		"default_fontname": "Arial",
		"gridonopen": 0,
		"gridsize": [
			8.0,
			8.0
		],
		"gridsnaponopen": 0,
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
		"devicewidth": 600.0,
		"description": "ThemeTile — native-first, theme-following Max for Live style tile prototype",
		"digest": "",
		"tags": "prototype,style-tile,theme",
		"style": "",
		"subpatcher_template": "",
		"title": "ThemeTile",
		"boxes": [
			{
				"box": {
					"background": 1,
					"bgcolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"border": 0,
					"filename": "theme_tile_hero.js",
					"id": "hero_ui",
					"ignoreclick": 1,
					"maxclass": "v8ui",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"parameter_enable": 0,
					"patching_rect": [
						20.0,
						60.0,
						192.0,
						152.0
					],
					"presentation": 1,
					"presentation_rect": [
						8.0,
						8.0,
						192.0,
						152.0
					]
				}
			},
			{
				"box": {
					"fontsize": 9.0,
					"id": "cap-1",
					"maxclass": "live.comment",
					"numinlets": 0,
					"numoutlets": 0,
					"patching_rect": [
						462.0,
						344.0,
						126.0,
						14.0
					],
					"presentation": 1,
					"presentation_rect": [
						462.0,
						26.0,
						126.0,
						14.0
					],
					"saved_attribute_attributes": {
						"textcolor": {
							"expression": "themecolor.live_control_fg"
						}
					},
					"suppressinlet": 1,
					"text": "Mode",
					"textcolor": [
						0.71,
						0.71,
						0.71,
						1.0
					],
					"textjustification": 0
				}
			},
			{
				"box": {
					"fontsize": 9.0,
					"id": "cap-2",
					"maxclass": "live.comment",
					"numinlets": 0,
					"numoutlets": 0,
					"patching_rect": [
						462.0,
						368.0,
						60.0,
						14.0
					],
					"presentation": 1,
					"presentation_rect": [
						462.0,
						74.0,
						60.0,
						14.0
					],
					"saved_attribute_attributes": {
						"textcolor": {
							"expression": "themecolor.live_control_fg"
						}
					},
					"suppressinlet": 1,
					"text": "Sync",
					"textcolor": [
						0.71,
						0.71,
						0.71,
						1.0
					],
					"textjustification": 0
				}
			},
			{
				"box": {
					"fontsize": 9.0,
					"id": "cap-3",
					"maxclass": "live.comment",
					"numinlets": 0,
					"numoutlets": 0,
					"patching_rect": [
						212.0,
						392.0,
						90.0,
						14.0
					],
					"presentation": 1,
					"presentation_rect": [
						212.0,
						104.0,
						90.0,
						14.0
					],
					"saved_attribute_attributes": {
						"textcolor": {
							"expression": "themecolor.live_control_fg"
						}
					},
					"suppressinlet": 1,
					"text": "Shape",
					"textcolor": [
						0.71,
						0.71,
						0.71,
						1.0
					],
					"textjustification": 0
				}
			},
			{
				"box": {
					"fontsize": 9.0,
					"id": "cap-4",
					"maxclass": "live.comment",
					"numinlets": 0,
					"numoutlets": 0,
					"patching_rect": [
						314.0,
						320.0,
						150.0,
						14.0
					],
					"presentation": 1,
					"presentation_rect": [
						314.0,
						104.0,
						150.0,
						14.0
					],
					"saved_attribute_attributes": {
						"textcolor": {
							"expression": "themecolor.live_control_fg"
						}
					},
					"suppressinlet": 1,
					"text": "Tone",
					"textcolor": [
						0.71,
						0.71,
						0.71,
						1.0
					],
					"textjustification": 0
				}
			},
			{
				"box": {
					"annotation_name": "Częstotliwość odcięcia",
					"annotation": "Ustawia częstotliwość odcięcia filtru w hercach. Wartość można automatyzować i mapować w Live.",
					"id": "cutoff-5",
					"maxclass": "live.dial",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						212.0,
						420.0,
						56.0,
						58.0
					],
					"presentation": 1,
					"presentation_rect": [
						212.0,
						26.0,
						56.0,
						58.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Cutoff",
							"parameter_shortname": "Cutoff",
							"parameter_type": 0,
							"parameter_mmin": 20.0,
							"parameter_mmax": 8000.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								1200
							],
							"parameter_order": 0,
							"parameter_modmode": 0,
							"parameter_unitstyle": 3.0
						}
					},
					"varname": "Cutoff",
					"appearance": 0,
					"needlemode": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-6",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						520.0,
						360.0,
						106.0,
						20.0
					],
					"text": "prepend cutoff"
				}
			},
			{
				"box": {
					"annotation_name": "Rezonans filtru",
					"annotation": "Podbija częstotliwości w pobliżu częstotliwości odcięcia. Wyższe wartości zwiększają rezonans i mogą wzmocnić sygnał przy odcięciu.",
					"id": "resonance-7",
					"maxclass": "live.dial",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						272.0,
						454.0,
						56.0,
						58.0
					],
					"presentation": 1,
					"presentation_rect": [
						272.0,
						26.0,
						56.0,
						58.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Resonance",
							"parameter_shortname": "Reso",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 100.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								35
							],
							"parameter_order": 1,
							"parameter_modmode": 0,
							"parameter_unitstyle": 5.0
						}
					},
					"varname": "Resonance",
					"appearance": 0,
					"needlemode": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-8",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						640.0,
						360.0,
						106.0,
						20.0
					],
					"text": "prepend resonance"
				}
			},
			{
				"box": {
					"annotation_name": "Nasycenie sygnału",
					"annotation": "Ustawia stopień nasycenia sygnału w decybelach. Wyższe wartości dodają cieplejszej barwy i zwiększają poziom wyjściowy.",
					"id": "drive-9",
					"maxclass": "live.dial",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						332.0,
						488.0,
						56.0,
						58.0
					],
					"presentation": 1,
					"presentation_rect": [
						332.0,
						26.0,
						56.0,
						58.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Drive",
							"parameter_shortname": "Drive",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 24.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								6
							],
							"parameter_order": 2,
							"parameter_modmode": 0,
							"parameter_unitstyle": 4.0
						}
					},
					"varname": "Drive",
					"appearance": 0,
					"needlemode": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-10",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						520.0,
						384.0,
						106.0,
						20.0
					],
					"text": "prepend drive"
				}
			},
			{
				"box": {
					"annotation_name": "Udział sygnału mokrego",
					"annotation": "Miesza sygnał przetworzony z sygnałem suchym. Wartość 100% odtwarza wyłącznie sygnał po przetworzeniu.",
					"id": "mix-11",
					"maxclass": "live.dial",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						392.0,
						522.0,
						56.0,
						58.0
					],
					"presentation": 1,
					"presentation_rect": [
						392.0,
						26.0,
						56.0,
						58.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Mix",
							"parameter_shortname": "Mix",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 100.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								100
							],
							"parameter_order": 3,
							"parameter_modmode": 0,
							"parameter_unitstyle": 5.0
						}
					},
					"varname": "Mix",
					"appearance": 0,
					"needlemode": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-12",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						640.0,
						384.0,
						106.0,
						20.0
					],
					"text": "prepend mix"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb filtru",
					"annotation": "Wybiera charakterystykę filtru: dolnoprzepustową, górnoprzepustową lub środkowoprzepustową. Zmiana trybu zachowuje ustawienia częstotliwości i rezonansu.",
					"id": "mode-13",
					"maxclass": "live.menu",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						462.0,
						420.0,
						126.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						462.0,
						42.0,
						126.0,
						20.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Mode",
							"parameter_shortname": "Mode",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_order": 4,
							"parameter_modmode": 0,
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"Lowpass",
								"Highpass",
								"Bandpass"
							]
						}
					},
					"varname": "Mode",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-14",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						520.0,
						408.0,
						106.0,
						20.0
					],
					"text": "prepend mode"
				}
			},
			{
				"box": {
					"annotation_name": "Synchronizacja tempa",
					"annotation": "Włącza synchronizację zmian barwy z tempem Live. Po wyłączeniu zmiany barwy działają w czasie swobodnym.",
					"id": "sync-15",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						462.0,
						454.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						462.0,
						90.0,
						22.0,
						22.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Sync",
							"parameter_shortname": "Sync",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								1
							],
							"parameter_order": 5,
							"parameter_modmode": 0,
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"Off",
								"On"
							]
						}
					},
					"varname": "Sync",
					"appearance": 0,
					"numoutlets": 1,
					"outlettype": [
						""
					]
				}
			},
			{
				"box": {
					"id": "prep-16",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						640.0,
						408.0,
						106.0,
						20.0
					],
					"text": "prepend sync"
				}
			},
			{
				"box": {
					"annotation_name": "Kształt modulacji",
					"annotation": "Wybiera przebieg modulacji barwy: łagodny, trójkątny lub schodkowy. Kształt wpływa na brzmienie, a nie na częstotliwość odcięcia.",
					"id": "shape-17",
					"maxclass": "live.menu",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						212.0,
						488.0,
						90.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						212.0,
						120.0,
						90.0,
						20.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Shape",
							"parameter_shortname": "Shape",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_order": 6,
							"parameter_modmode": 0,
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"Smooth",
								"Triangle",
								"Stepped"
							]
						}
					},
					"varname": "Shape",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					]
				}
			},
			{
				"box": {
					"id": "prep-18",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						520.0,
						432.0,
						106.0,
						20.0
					],
					"text": "prepend shape"
				}
			},
			{
				"box": {
					"annotation_name": "Charakter barwy",
					"annotation": "Przełącza między ciepłym a jasnym wariantem barwy. Wariant jasny podkreśla wysokie częstotliwości, a ciepły łagodzi ich poziom.",
					"id": "tone-19",
					"maxclass": "live.tab",
					"numinlets": 1,
					"parameter_enable": 1,
					"patching_rect": [
						314.0,
						522.0,
						150.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						314.0,
						120.0,
						150.0,
						20.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Tone",
							"parameter_shortname": "Tone",
							"parameter_type": 2,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_order": 7,
							"parameter_modmode": 0,
							"parameter_unitstyle": 0.0,
							"parameter_enum": [
								"Warm",
								"Bright"
							]
						}
					},
					"varname": "Tone",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 9.0,
					"mode": 0,
					"multiline": 0,
					"num_lines_patching": 1,
					"num_lines_presentation": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"rounded": 2.0,
					"spacing_x": 0.0,
					"spacing_y": 0.0
				}
			},
			{
				"box": {
					"id": "prep-20",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						640.0,
						432.0,
						106.0,
						20.0
					],
					"text": "prepend tone"
				}
			},
			{
				"box": {
					"id": "livecolors-21",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"bang"
					],
					"patching_rect": [
						520.0,
						300.0,
						100.0,
						20.0
					],
					"text": "live.colors"
				}
			},
			{
				"box": {
					"id": "plugin-22",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						"signal"
					],
					"patching_rect": [
						740.0,
						300.0,
						70.0,
						20.0
					],
					"text": "plugin~"
				}
			},
			{
				"box": {
					"id": "plugout-23",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"outlettype": [],
					"patching_rect": [
						840.0,
						300.0,
						70.0,
						20.0
					],
					"text": "plugout~"
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"source": [
						"cutoff-5",
						0
					],
					"destination": [
						"prep-6",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-6",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"resonance-7",
						0
					],
					"destination": [
						"prep-8",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-8",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"drive-9",
						0
					],
					"destination": [
						"prep-10",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-10",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"mix-11",
						0
					],
					"destination": [
						"prep-12",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-12",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"mode-13",
						0
					],
					"destination": [
						"prep-14",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-14",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"sync-15",
						0
					],
					"destination": [
						"prep-16",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-16",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"shape-17",
						0
					],
					"destination": [
						"prep-18",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-18",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"tone-19",
						0
					],
					"destination": [
						"prep-20",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"prep-20",
						0
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"livecolors-21",
						1
					],
					"destination": [
						"hero_ui",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"plugin-22",
						0
					],
					"destination": [
						"plugout-23",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"plugin-22",
						1
					],
					"destination": [
						"plugout-23",
						1
					]
				}
			}
		],
		"dependency_cache": [],
		"latency": 0,
		"autosave": 0
	}
}