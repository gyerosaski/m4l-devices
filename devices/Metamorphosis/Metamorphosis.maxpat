{
	"patcher": {
		"fileversion": 1,
		"appversion": {
			"major": 7,
			"minor": 3,
			"revision": 4,
			"architecture": "x64",
			"modernui": 1
		},
		"rect": [
			40.0,
			60.0,
			1320.0,
			600.0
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
		"devicewidth": 1054.0,
		"description": "Metamorphosis — additive and phase-shifting arpeggiator (Philip Glass-inspired)",
		"digest": "",
		"tags": "",
		"style": "",
		"subpatcher_template": "",
		"title": "Metamorphosis",
		"boxes": [
			{
				"box": {
					"background": 1,
					"border": 0,
					"filename": "metamorphosis_ui.js",
					"id": "obj-1",
					"ignoreclick": 1,
					"jsarguments": [],
					"maxclass": "jsui",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"parameter_enable": 0,
					"patching_rect": [
						40.0,
						160.0,
						1054.0,
						176.0
					],
					"presentation": 1,
					"presentation_rect": [
						0.0,
						0.0,
						1054.0,
						176.0
					]
				}
			},
			{
				"box": {
					"id": "midiin_obj",
					"maxclass": "newobj",
					"numinlets": 0,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						20.0,
						220.0,
						70.0,
						20.0
					],
					"text": "midiin"
				}
			},
			{
				"box": {
					"id": "engine_js",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"patching_rect": [
						120.0,
						220.0,
						200.0,
						20.0
					],
					"text": "js metamorphosis.js"
				}
			},
			{
				"box": {
					"id": "midiout_obj",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 0,
					"outlettype": [],
					"patching_rect": [
						360.0,
						220.0,
						70.0,
						20.0
					],
					"text": "midiout"
				}
			},
			{
				"box": {
					"id": "thisdev_obj",
					"maxclass": "newobj",
					"numinlets": 0,
					"numoutlets": 3,
					"outlettype": [
						"bang",
						"int",
						"int"
					],
					"patching_rect": [
						20.0,
						260.0,
						110.0,
						20.0
					],
					"text": "live.thisdevice"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Liczba oktaw drabiny",
					"annotation": "Ustawia liczbę oktaw akordu wchodzących do drabiny: od 1 do 3. Większa wartość rozszerza zakres dostępnych nut i pozwala uzyskać szersze arpeggio.",
					"id": "obj-2",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						30.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						276.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								2
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Octaves",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 3,
							"parameter_order": 0,
							"parameter_shortname": "Octaves",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Octaves"
				}
			},
			{
				"box": {
					"id": "obj-3",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend octaves"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Początkowa liczba nut",
					"annotation": "Ustawia liczbę aktywnych stopni drabiny na początku procesu: od 1 do 12. Jeśli wartość jest mniejsza od Target, nuty są stopniowo dodawane, a jeśli większa — odejmowane.",
					"id": "obj-4",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						106.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						329.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								2
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Start Notes",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 12,
							"parameter_order": 1,
							"parameter_shortname": "Start",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Start Notes"
				}
			},
			{
				"box": {
					"id": "obj-5",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend startnotes"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Docelowa liczba nut",
					"annotation": "Ustawia końcową liczbę aktywnych stopni drabiny: od 1 do 12. Proces zmierza do niej o jeden stopień co Evolve Bars taktów; wartość mniejsza od Start oznacza odejmowanie nut.",
					"id": "obj-6",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						182.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						382.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								6
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Target Notes",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 12,
							"parameter_order": 2,
							"parameter_shortname": "Target",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Target Notes"
				}
			},
			{
				"box": {
					"id": "obj-7",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend targetnotes"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Tempo zmian drabiny",
					"annotation": "Określa, co ile taktów zmienia się liczba aktywnych nut: od 1 do 16. Wartość 1 oznacza zmianę co takt, a 2 — co dwa takty.",
					"id": "obj-8",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						258.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						435.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								2
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Evolve Bars",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 16,
							"parameter_order": 3,
							"parameter_shortname": "Evolve",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Evolve Bars"
				}
			},
			{
				"box": {
					"id": "obj-9",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend evolvebars"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Interwał dryfu fazy",
					"annotation": "Ustawia, co ile taktów głos B przesuwa fazę o wartość Drift Steps: od 0 do 16. Wartość 0 wyłącza dryf fazy, a 1 przesuwa głos B co takt.",
					"id": "obj-10",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						334.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						488.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								4
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Drift Bars",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 16,
							"parameter_order": 4,
							"parameter_shortname": "Drift Bars",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Drift Bars"
				}
			},
			{
				"box": {
					"id": "obj-11",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend driftbars"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Krok dryfu fazy",
					"annotation": "Określa, o ile kroków wzorca głos B przesuwa się przy każdym dryfie: od 1 do 8. Większa wartość mocniej rozsuwa głosy A i B.",
					"id": "obj-12",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						410.0,
						330.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						541.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Drift Steps",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 8,
							"parameter_order": 5,
							"parameter_shortname": "Drift Steps",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Drift Steps"
				}
			},
			{
				"box": {
					"id": "obj-13",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend driftsteps"
				}
			},
			{
				"box": {
					"appearance": 0,
					"rounded": 2.0,
					"annotation_name": "Głos A",
					"annotation": "Włącza lub wyłącza głos A. Wyłączenie natychmiast zwalnia jego brzmiące nuty, a ustawienia głosu pozostają zapamiętane.",
					"id": "obj-14",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"parameter_enable": 1,
					"patching_rect": [
						486.0,
						330.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						610.0,
						42.0,
						22.0,
						22.0
					],
					"bgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"bgoncolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activebgoncolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"saved_attribute_attributes": {
						"bgcolor": {
							"expression": ""
						},
						"bgoncolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A On",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 6,
							"parameter_shortname": "A On",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Off",
								"On"
							]
						}
					},
					"varname": "A On"
				}
			},
			{
				"box": {
					"id": "obj-15",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend aon"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Długość kroku głosu A",
					"annotation": "Wybiera podstawową długość kroku głosu A: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny — prosty, triolowy lub z kropką — ustawia sąsiedni przełącznik A Rate Mode.",
					"id": "obj-16",
					"maxclass": "live.menu",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						562.0,
						330.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						642.0,
						43.0,
						56.0,
						20.0
					],
					"bgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"activebgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"hltcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"hlttextcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								2
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Rate",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 4,
							"parameter_order": 7,
							"parameter_shortname": "A Rate",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1/32",
								"1/16",
								"1/8",
								"1/4",
								"1/2"
							]
						}
					},
					"varname": "A Rate"
				}
			},
			{
				"box": {
					"id": "obj-17",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend arate"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb długości kroku głosu A",
					"annotation": "Wybiera wariant rytmiczny podstawowej długości kroku głosu A: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Na przykład 1/8 z trybem Triplet daje 1/8T.",
					"appearance": 0,
					"id": "obj-18",
					"maxclass": "live.tab",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						160.0,
						400.0,
						108.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						702.0,
						43.0,
						108.0,
						20.0
					],
					"fontname": "Ableton Sans Small",
					"fontsize": 8.5,
					"mode": 0,
					"multiline": 0,
					"num_lines_patching": 1,
					"num_lines_presentation": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"rounded": 2.0,
					"bgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"bgoncolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activebgoncolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"textcolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"textoncolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Rate Mode",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 2,
							"parameter_order": 8,
							"parameter_shortname": "A Rate Mode",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Straight",
								"Triplet",
								"Dotted"
							]
						}
					},
					"varname": "A Rate Mode"
				}
			},
			{
				"box": {
					"id": "obj-19",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend aratemode"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Kształt konturu głosu A",
					"annotation": "Wybiera kształt konturu głosu A: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Trill, Wave, Rock, Pedal i Fifth skupiają się na wybranych stopniach, a Block gra naprzemiennie dolną parę i górny blok (do 3 nut).",
					"id": "obj-20",
					"maxclass": "live.menu",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						714.0,
						330.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						816.0,
						43.0,
						68.0,
						20.0
					],
					"bgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"activebgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"hltcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"hlttextcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Shape",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 11,
							"parameter_order": 9,
							"parameter_shortname": "A Shape",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Up",
								"Down",
								"UpDown",
								"DownUp",
								"OutIn",
								"InOut",
								"Trill",
								"Wave",
								"Rock",
								"Pedal",
								"Fifth",
								"Block"
							]
						}
					},
					"varname": "A Shape"
				}
			},
			{
				"box": {
					"id": "obj-21",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend ashape"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Przesunięcie fazy głosu A",
					"annotation": "Ustawia stałe przesunięcie głosu A w krokach wzorca: od 0 do 15. Wartość 0 zaczyna kontur od pierwszego kroku, a większe wartości przesuwają go w przód.",
					"id": "obj-22",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						30.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						892.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Phase",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 15,
							"parameter_order": 10,
							"parameter_shortname": "A Phase",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "A Phase"
				}
			},
			{
				"box": {
					"id": "obj-23",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend aphase"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Długość nut głosu A",
					"annotation": "Ustawia długość nut głosu A jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato).",
					"id": "obj-24",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						106.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						940.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								70
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Gate",
							"parameter_modmode": 0,
							"parameter_mmin": 5,
							"parameter_mmax": 200,
							"parameter_order": 11,
							"parameter_shortname": "A Gate",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "A Gate"
				}
			},
			{
				"box": {
					"id": "obj-25",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend agate"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Transpozycja oktawowa głosu A",
					"annotation": "Przesuwa głos A w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości.",
					"id": "obj-26",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						182.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						988.0,
						31.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "A Octave",
							"parameter_modmode": 0,
							"parameter_mmin": -2,
							"parameter_mmax": 2,
							"parameter_order": 12,
							"parameter_shortname": "A Octave",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 2,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "A Octave"
				}
			},
			{
				"box": {
					"id": "obj-27",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend aoct"
				}
			},
			{
				"box": {
					"appearance": 0,
					"rounded": 2.0,
					"annotation_name": "Głos B",
					"annotation": "Włącza lub wyłącza głos B, czyli głos fazowy. Wyłączenie natychmiast zwalnia jego nuty, a ustawienia głosu pozostają zapamiętane.",
					"id": "obj-28",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"parameter_enable": 1,
					"patching_rect": [
						258.0,
						400.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						274.0,
						129.0,
						22.0,
						22.0
					],
					"bgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"bgoncolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activebgoncolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"saved_attribute_attributes": {
						"bgcolor": {
							"expression": ""
						},
						"bgoncolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B On",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 13,
							"parameter_shortname": "B On",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Off",
								"On"
							]
						}
					},
					"varname": "B On"
				}
			},
			{
				"box": {
					"id": "obj-29",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend bon"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Długość kroku głosu B",
					"annotation": "Wybiera podstawową długość kroku głosu B: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny ustawia sąsiedni przełącznik B Rate Mode, niezależnie od głosu A.",
					"id": "obj-30",
					"maxclass": "live.menu",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						334.0,
						400.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						306.0,
						130.0,
						56.0,
						20.0
					],
					"bgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"activebgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"hltcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"hlttextcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Rate",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 4,
							"parameter_order": 14,
							"parameter_shortname": "B Rate",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1/32",
								"1/16",
								"1/8",
								"1/4",
								"1/2"
							]
						}
					},
					"varname": "B Rate"
				}
			},
			{
				"box": {
					"id": "obj-31",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend brate"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb długości kroku głosu B",
					"annotation": "Wybiera wariant rytmiczny podstawowej długości kroku głosu B: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Różne tryby głosów A i B tworzą polirytmię.",
					"appearance": 0,
					"id": "obj-32",
					"maxclass": "live.tab",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						160.0,
						470.0,
						108.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						366.0,
						130.0,
						108.0,
						20.0
					],
					"fontname": "Ableton Sans Small",
					"fontsize": 8.5,
					"mode": 0,
					"multiline": 0,
					"num_lines_patching": 1,
					"num_lines_presentation": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"rounded": 2.0,
					"bgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
						1.0
					],
					"bgoncolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activebgoncolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"textcolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"textoncolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Rate Mode",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 2,
							"parameter_order": 15,
							"parameter_shortname": "B Rate Mode",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Straight",
								"Triplet",
								"Dotted"
							]
						}
					},
					"varname": "B Rate Mode"
				}
			},
			{
				"box": {
					"id": "obj-33",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend bratemode"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Kształt konturu głosu B",
					"annotation": "Wybiera kształt konturu głosu B: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Kształt działa na tej samej drabinie co głos A, ale z własną fazą; Block może grać kilka nut w jednym kroku.",
					"id": "obj-34",
					"maxclass": "live.menu",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						486.0,
						400.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						480.0,
						130.0,
						68.0,
						20.0
					],
					"bgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"activebgcolor": [
						0.149,
						0.149,
						0.149,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"hltcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"hlttextcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								2
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Shape",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 11,
							"parameter_order": 16,
							"parameter_shortname": "B Shape",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Up",
								"Down",
								"UpDown",
								"DownUp",
								"OutIn",
								"InOut",
								"Trill",
								"Wave",
								"Rock",
								"Pedal",
								"Fifth",
								"Block"
							]
						}
					},
					"varname": "B Shape"
				}
			},
			{
				"box": {
					"id": "obj-35",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend bshape"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Początkowa faza głosu B",
					"annotation": "Ustawia początkową fazę głosu B w krokach wzorca: od 0 do 15. Do tej wartości co Drift Bars taktów dodawany jest dryf fazy.",
					"id": "obj-36",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						562.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						556.0,
						118.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Phase",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 15,
							"parameter_order": 17,
							"parameter_shortname": "B Phase",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "B Phase"
				}
			},
			{
				"box": {
					"id": "obj-37",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend bphase"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Długość nut głosu B",
					"annotation": "Ustawia długość nut głosu B jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato).",
					"id": "obj-38",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						638.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						604.0,
						118.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								55
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Gate",
							"parameter_modmode": 0,
							"parameter_mmin": 5,
							"parameter_mmax": 200,
							"parameter_order": 18,
							"parameter_shortname": "B Gate",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "B Gate"
				}
			},
			{
				"box": {
					"id": "obj-39",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend bgate"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Transpozycja oktawowa głosu B",
					"annotation": "Przesuwa głos B w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości.",
					"id": "obj-40",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						714.0,
						400.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						652.0,
						118.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "B Octave",
							"parameter_modmode": 0,
							"parameter_mmin": -2,
							"parameter_mmax": 2,
							"parameter_order": 19,
							"parameter_shortname": "B Octave",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 2,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "B Octave"
				}
			},
			{
				"box": {
					"id": "obj-41",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend boct"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Bazowe velocity nut",
					"annotation": "Ustawia podstawowe velocity generowanych nut: od 1 do 127. Do tej wartości dodawany jest Accent, gdy nuta wypada na pierwszym stopniu drabiny.",
					"id": "obj-42",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						30.0,
						470.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						724.0,
						118.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								96
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Velocity",
							"parameter_modmode": 0,
							"parameter_mmin": 1,
							"parameter_mmax": 127,
							"parameter_order": 20,
							"parameter_shortname": "Velocity",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Velocity"
				}
			},
			{
				"box": {
					"id": "obj-43",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend velocity"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Akcent pierwszego stopnia",
					"annotation": "Ustawia wartość dodawaną do velocity, gdy grany jest pierwszy stopień drabiny: od 0 do 40. Wartość 0 wyłącza akcentowanie.",
					"id": "obj-44",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						106.0,
						470.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						778.0,
						118.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								12
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Accent",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 40,
							"parameter_order": 21,
							"parameter_shortname": "Accent",
							"parameter_type": 1,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activefgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"fgdialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlemode": 1,
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					],
					"varname": "Accent"
				}
			},
			{
				"box": {
					"id": "obj-45",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend accent"
				}
			},
			{
				"box": {
					"annotation": "Pokazuje drabinę akordu z aktywnymi stopniami i znacznikami ostatnio zagranych nut głosów A i B.",
					"annotation_name": "Widok drabiny",
					"appearance": 0,
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"activebgoncolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activetextcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activetextoncolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"bgoncolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"fontname": "Ableton Sans Small",
					"fontsize": 9.0,
					"id": "view_ladder",
					"maxclass": "live.text",
					"mode": 0,
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"parameter_enable": 0,
					"patching_rect": [
						510.0,
						470.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						18.0,
						10.0,
						56.0,
						18.0
					],
					"rounded": 0.0,
					"text": "Ladder",
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"textoffcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"texton": "Ladder"
				}
			},
			{
				"box": {
					"annotation": "Pokazuje przebieg generowanych nut w czasie: historię i podgląd nadchodzących kroków głosów A i B, wysokości i długości nut, aktywne stopnie procesu oraz fazę głosu B.",
					"annotation_name": "Widok przebiegu",
					"appearance": 0,
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"activebgoncolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activetextcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activetextoncolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"bgoncolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"fontname": "Ableton Sans Small",
					"fontsize": 9.0,
					"id": "view_pattern",
					"maxclass": "live.text",
					"mode": 0,
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"parameter_enable": 0,
					"patching_rect": [
						510.0,
						470.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						78.0,
						10.0,
						60.0,
						18.0
					],
					"rounded": 0.0,
					"text": "Pattern",
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"textoffcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"texton": "Pattern"
				}
			},
			{
				"box": {
					"id": "obj-46",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend viewladder"
				}
			},
			{
				"box": {
					"id": "obj-47",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						0.0,
						430.0,
						110.0,
						20.0
					],
					"text": "prepend viewpattern"
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"midiin_obj",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"thisdev_obj",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"midiout_obj",
						0
					],
					"source": [
						"engine_js",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-3",
						0
					],
					"source": [
						"obj-2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-5",
						0
					],
					"source": [
						"obj-4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-7",
						0
					],
					"source": [
						"obj-6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-9",
						0
					],
					"source": [
						"obj-8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-11",
						0
					],
					"source": [
						"obj-10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-13",
						0
					],
					"source": [
						"obj-12",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-13",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-15",
						0
					],
					"source": [
						"obj-14",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-15",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-17",
						0
					],
					"source": [
						"obj-16",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-17",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-19",
						0
					],
					"source": [
						"obj-18",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-19",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-21",
						0
					],
					"source": [
						"obj-20",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-21",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-23",
						0
					],
					"source": [
						"obj-22",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-23",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-25",
						0
					],
					"source": [
						"obj-24",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-25",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-27",
						0
					],
					"source": [
						"obj-26",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-27",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-29",
						0
					],
					"source": [
						"obj-28",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-29",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-31",
						0
					],
					"source": [
						"obj-30",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-31",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-33",
						0
					],
					"source": [
						"obj-32",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-33",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-35",
						0
					],
					"source": [
						"obj-34",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-35",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-37",
						0
					],
					"source": [
						"obj-36",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-37",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-39",
						0
					],
					"source": [
						"obj-38",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-39",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-41",
						0
					],
					"source": [
						"obj-40",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-41",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-43",
						0
					],
					"source": [
						"obj-42",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-43",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-45",
						0
					],
					"source": [
						"obj-44",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"engine_js",
						0
					],
					"source": [
						"obj-45",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-46",
						0
					],
					"source": [
						"view_ladder",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-47",
						0
					],
					"source": [
						"view_pattern",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-1",
						0
					],
					"source": [
						"obj-46",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-1",
						0
					],
					"source": [
						"obj-47",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-1",
						0
					],
					"source": [
						"engine_js",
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