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
		"description": "Play semantic cue points stored in WAV cue chunks via MIDI notes; per-cue Gate/Fade/Reverse/Pitch inspector; global varispeed/pitchshift~ pitch algorithm.",
		"digest": "",
		"tags": "",
		"style": "",
		"subpatcher_template": "",
		"title": "CueSampler",
		"boxes": [
			{
				"box": {
					"id": "obj-bg",
					"maxclass": "jsui",
					"patching_rect": [
						40.0,
						120.0,
						480.0,
						168.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"filename": "cuesampler_ui.js",
					"jsarguments": [
						"docked"
					],
					"background": 1,
					"border": 0,
					"ignoreclick": 1,
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						0.0,
						0.0,
						480.0,
						168.0
					]
				}
			},
			{
				"box": {
					"id": "obj-pos",
					"maxclass": "textedit",
					"patching_rect": [
						24.0,
						5.0,
						442.0,
						16.0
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
					"fontname": "Ableton Sans Small",
					"fontsize": 9.4,
					"wordwrap": 0,
					"autoscroll": 1,
					"nosymquotes": 1,
					"bgcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"textcolor": [
						0.76,
						0.76,
						0.76,
						1.0
					],
					"rounded": 0.0,
					"presentation": 1,
					"presentation_rect": [
						24,
						5,
						442,
						16
					],
					"annotation_name": "Pasek statusu",
					"annotation": "Pokazuje stan urządzenia, wybrany region i aktualnie trzymany klawisz wariantu."
				}
			},
			{
				"box": {
					"id": "obj-name",
					"maxclass": "textedit",
					"patching_rect": [
						92.0,
						23.0,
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
					"fontname": "Ableton Sans Small",
					"fontsize": 9.6,
					"wordwrap": 0,
					"autoscroll": 1,
					"nosymquotes": 1,
					"bgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 3.0,
					"presentation": 1,
					"presentation_rect": [
						92.0,
						23.0,
						252.0,
						20.0
					],
					"parameter_enable": 0,
					"annotation_name": "Nazwa regionu",
					"annotation": "Pole nazwy wybranego regionu. Naciśnij Set lub Enter, aby zmienić nazwę i zapisać ją w pliku WAV."
				}
			},
			{
				"box": {
					"id": "obj-btn-setname",
					"maxclass": "live.text",
					"patching_rect": [
						348.0,
						23.0,
						38.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						348.0,
						23.0,
						38.0,
						20.0
					],
					"mode": 0,
					"appearance": 0,
					"text": "Set",
					"texton": "Set",
					"fontname": "Ableton Sans Small",
					"fontsize": 9.0,
					"rounded": 0.0,
					"bgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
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
					"textoffcolor": [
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
					"bordercolor": [
						0.251,
						0.251,
						0.251,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"annotation_name": "Set",
					"annotation": "Zmienia nazwę wybranego regionu na tekst z pola obok. Nowa etykieta trafia do pliku WAV i stanu projektu."
				}
			},
			{
				"box": {
					"id": "obj-btn-del",
					"maxclass": "live.text",
					"patching_rect": [
						390.0,
						23.0,
						46.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						390.0,
						23.0,
						46.0,
						20.0
					],
					"mode": 0,
					"appearance": 0,
					"text": "Delete",
					"texton": "Delete",
					"fontname": "Ableton Sans Small",
					"fontsize": 9.0,
					"rounded": 0.0,
					"bgcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"activebgcolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bgoncolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"activebgoncolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"textcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"activetextcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"textoffcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"activetextoncolor": [
						0.059,
						0.059,
						0.059,
						1.0
					],
					"bordercolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"focusbordercolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"annotation_name": "Delete",
					"annotation": "Usuwa wybrany region i wszystkie jego warianty wysokości z pliku WAV."
				}
			},
			{
				"box": {
					"id": "obj-btn-pop",
					"maxclass": "live.text",
					"patching_rect": [
						440.0,
						23.0,
						32.0,
						20.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"parameter_enable": 0,
					"presentation": 1,
					"presentation_rect": [
						440.0,
						23.0,
						32.0,
						20.0
					],
					"mode": 0,
					"appearance": 0,
					"text": "⧉",
					"texton": "⧉",
					"fontname": "Segoe UI Symbol",
					"fontsize": 10.0,
					"rounded": 0.0,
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
					"textoffcolor": [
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
					"annotation_name": "Pop out",
					"annotation": "Otwiera odłączone okno z dużym waveformem, listą regionów i panelem Pitch pads."
				}
			},
			{
				"box": {
					"id": "obj-drop",
					"maxclass": "dropfile",
					"patching_rect": [
						8.0,
						45.0,
						464.0,
						55.0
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
						0.141,
						0.141,
						0.141,
						1.0
					],
					"ignoreclick": 1,
					"presentation": 1,
					"presentation_rect": [
						8,
						45,
						464,
						55
					],
					"annotation_name": "Waveform",
					"annotation": "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, a Ctrl+kółko zoomuje."
				}
			},
			{
				"box": {
					"id": "obj-wave",
					"maxclass": "jsui",
					"patching_rect": [
						8.0,
						45.0,
						464.0,
						55.0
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
						8,
						45,
						464,
						55
					],
					"annotation_name": "Waveform",
					"annotation": "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, a Ctrl+kółko zoomuje."
				}
			},
			{
				"box": {
					"id": "obj-mode",
					"maxclass": "live.tab",
					"patching_rect": [
						8.0,
						118.0,
						52.0,
						40.0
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
						8.0,
						118.0,
						52.0,
						40.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Mode",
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
								"Trigger",
								"Gate"
							]
						}
					},
					"varname": "Cue_Mode",
					"annotation_name": "Tryb odtwarzania",
					"annotation": "Wybiera sposób odtwarzania regionu. Trigger gra cały region do końca i ignoruje puszczenie pada; Gate gra tylko dopóki pad jest trzymany, a po puszczeniu uruchamia wybrzmienie Fade Out.",
					"fontname": "Ableton Sans Small",
					"fontsize": 8.5,
					"appearance": 0,
					"rounded": 2.0,
					"num_lines_patching": 2,
					"num_lines_presentation": 2,
					"multiline": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"bgcolor": [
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
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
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
					]
				}
			},
			{
				"box": {
					"id": "obj-reverse",
					"maxclass": "live.toggle",
					"patching_rect": [
						70.0,
						127.0,
						22.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"presentation": 1,
					"presentation_rect": [
						70.0,
						127.0,
						22.0,
						22.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Reverse",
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
								"Off",
								"On"
							]
						}
					},
					"varname": "Cue_Reverse",
					"annotation_name": "Odtwarzanie wstecz",
					"annotation": "Włącza odtwarzanie regionu od końca do początku. Po wyłączeniu region gra normalnie, od początku do końca.",
					"appearance": 0,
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
					]
				}
			},
			{
				"box": {
					"id": "obj-fadein",
					"maxclass": "live.numbox",
					"patching_rect": [
						102.0,
						126.0,
						52.0,
						24.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						102.0,
						126.0,
						52.0,
						24.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Fade In",
							"parameter_shortname": "Fade In",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 5000.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 2.0
						}
					},
					"varname": "Cue_Fade_In",
					"annotation_name": "Czas narastania",
					"annotation": "Ustawia czas liniowego narastania głośności na początku regionu w milisekundach (0–5000 ms). Jeśli fade jest dłuższy niż region, zostaje proporcjonalnie skrócony.",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 9.2,
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"textcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"tricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"tricolor2": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activetricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"activetricolor2": [
						1.0,
						0.678431,
						0.337255,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-fadeout",
					"maxclass": "live.numbox",
					"patching_rect": [
						164.0,
						126.0,
						52.0,
						24.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						164.0,
						126.0,
						52.0,
						24.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Fade Out",
							"parameter_shortname": "Fade Out",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 5000.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 2.0
						}
					},
					"varname": "Cue_Fade_Out",
					"annotation_name": "Czas wybrzmienia",
					"annotation": "Ustawia czas liniowego wybrzmienia na końcu regionu w milisekundach (0–5000 ms). W trybie Gate określa też czas wybrzmienia po puszczeniu pada.",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 9.2,
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"textcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"tricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"tricolor2": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activetricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"activetricolor2": [
						1.0,
						0.678431,
						0.337255,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-pitch",
					"maxclass": "live.numbox",
					"patching_rect": [
						226.0,
						126.0,
						48.0,
						24.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						226.0,
						126.0,
						48.0,
						24.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Pitch",
							"parameter_shortname": "Pitch",
							"parameter_type": 0,
							"parameter_mmin": -48.0,
							"parameter_mmax": 48.0,
							"parameter_initial_enable": 1,
							"parameter_initial": [
								0
							],
							"parameter_unitstyle": 7.0
						}
					},
					"varname": "Cue_Pitch",
					"annotation_name": "Przesunięcie wysokości",
					"annotation": "Przesuwa wysokość wybranego wariantu regionu w półtonach (od –48 do +48). W trybie Varispeed zmienia też tempo odtwarzania, a w trybie Pitchshift~ zachowuje czas trwania regionu.",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 9.2,
					"activebgcolor": [
						0.114,
						0.114,
						0.114,
						1.0
					],
					"textcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"tricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"tricolor2": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activetricolor": [
						0.667,
						0.667,
						0.667,
						1.0
					],
					"activetricolor2": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-pitchmode",
					"maxclass": "live.tab",
					"patching_rect": [
						284.0,
						118.0,
						66.0,
						40.0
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
						284.0,
						118.0,
						66.0,
						40.0
					],
					"parameter_enable": 1,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "Pitch Alg",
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
								"Varispeed",
								"Pitchshift~"
							]
						}
					},
					"varname": "Pitch_Algorithm",
					"annotation_name": "Algorytm pitch shiftu",
					"annotation": "Wybiera globalny algorytm zmiany wysokości dla wszystkich regionów. Varispeed zmienia prędkość odtwarzania, a Pitchshift~ zmienia wysokość bez zmiany czasu trwania.",
					"fontname": "Ableton Sans Small",
					"fontsize": 8.0,
					"appearance": 0,
					"rounded": 2.0,
					"num_lines_patching": 2,
					"num_lines_presentation": 2,
					"multiline": 1,
					"spacing_x": 0.0,
					"spacing_y": 0.0,
					"bgcolor": [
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
					"activebgcolor": [
						0.165,
						0.165,
						0.165,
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
					]
				}
			},
			{
				"box": {
					"id": "obj-pitchquality",
					"maxclass": "live.menu",
					"patching_rect": [
						360.0,
						126.0,
						60.0,
						24.0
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
						360.0,
						126.0,
						60.0,
						24.0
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
								"Basic",
								"Good",
								"Better",
								"Best"
							]
						}
					},
					"varname": "Pitch_Quality",
					"annotation_name": "Jakość pitch shiftu",
					"annotation": "Wybiera jakość algorytmu Pitchshift~: Basic, Good, Better lub Best. Ustawienie działa natychmiast i nie wpływa na tryb Varispeed.",
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 9.2,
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
					]
				}
			},
			{
				"box": {
					"id": "obj-gain",
					"maxclass": "live.dial",
					"patching_rect": [
						428.0,
						116.0,
						44.0,
						44.0
					],
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						428.0,
						116.0,
						44.0,
						44.0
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
					"annotation_name": "Wzmocnienie wyjścia",
					"annotation": "Ustawia globalny poziom wyjścia urządzenia w zakresie 0–200% (domyślnie 100%). Zmiana działa również na aktualnie odtwarzany głos.",
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"activedialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activefgdialcolor": [
						0.298,
						0.298,
						0.298,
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
						0.298,
						0.298,
						0.298,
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
						0.298,
						0.298,
						0.298,
						1.0
					],
					"triangle": 1,
					"tricolor": [
						0.0,
						0.0,
						0.0,
						0.0
					]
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
					"numoutlets": 12,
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
						""
					],
					"text": "route mode reverse pitch fadein fadeout name pitchmode pitchquality slotinfo variantinfo nameclear",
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
					"id": "obj-set-name",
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
					"id": "obj-set-pitchmode",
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
					"id": "obj-set-pitchquality",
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
					"id": "obj-msg-nameclear",
					"maxclass": "message",
					"patching_rect": [
						1320.0,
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
					"id": "obj-ui-reverse",
					"maxclass": "newobj",
					"patching_rect": [
						700.0,
						480.0,
						120.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend ui_reverse",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-ui-gain",
					"maxclass": "newobj",
					"patching_rect": [
						840.0,
						480.0,
						110.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend ui_gain",
					"fontname": "Arial Bold",
					"fontsize": 10.0
				}
			},
			{
				"box": {
					"id": "obj-gainout",
					"maxclass": "newobj",
					"patching_rect": [
						980.0,
						480.0,
						130.0,
						22.0
					],
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"text": "prepend outputvalue",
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
									"id": "pop-bg",
									"maxclass": "jsui",
									"patching_rect": [
										40.0,
										40.0,
										1000.0,
										660.0
									],
									"numinlets": 1,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"filename": "cuesampler_ui.js",
									"jsarguments": [
										"popup"
									],
									"background": 1,
									"border": 0,
									"ignoreclick": 1,
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										0.0,
										0.0,
										1000.0,
										660.0
									]
								}
							},
							{
								"box": {
									"id": "pop-del",
									"maxclass": "live.text",
									"patching_rect": [
										880.0,
										32.0,
										112.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										880.0,
										32.0,
										112.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "Delete cue",
									"texton": "Delete cue",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"activebgcolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activebgoncolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"textcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activetextcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"textoffcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"focusbordercolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"annotation_name": "Usuń region",
									"annotation": "Usuwa wybrany region i wszystkie jego warianty wysokości."
								}
							},
							{
								"box": {
									"id": "pop-pos",
									"maxclass": "textedit",
									"patching_rect": [
										28.0,
										10.0,
										950.0,
										16.0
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
									"fontname": "Ableton Sans Small",
									"fontsize": 9.4,
									"wordwrap": 0,
									"autoscroll": 1,
									"nosymquotes": 1,
									"bgcolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"textcolor": [
										0.76,
										0.76,
										0.76,
										1.0
									],
									"rounded": 0.0,
									"presentation": 1,
									"presentation_rect": [
										28,
										10,
										950,
										16
									],
									"annotation_name": "Pasek statusu",
									"annotation": "Pokazuje stan odtwarzania, wybrany region i aktualnie trzymany klawisz wariantu."
								}
							},
							{
								"box": {
									"id": "pop-drop",
									"maxclass": "dropfile",
									"patching_rect": [
										8.0,
										58.0,
										984.0,
										340.0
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
										0.141,
										0.141,
										0.141,
										1.0
									],
									"ignoreclick": 1,
									"presentation": 1,
									"presentation_rect": [
										8,
										58,
										984,
										340
									],
									"annotation_name": "Waveform",
									"annotation": "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, Alt+dwuklik usuwa region, a Ctrl+kółko zoomuje."
								}
							},
							{
								"box": {
									"id": "pop-wave",
									"maxclass": "jsui",
									"patching_rect": [
										8.0,
										58.0,
										984.0,
										340.0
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
										8,
										58,
										984,
										340
									],
									"annotation_name": "Waveform",
									"annotation": "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, Alt+dwuklik usuwa region, a Ctrl+kółko zoomuje."
								}
							},
							{
								"box": {
									"id": "pop-insplabel",
									"maxclass": "live.comment",
									"patching_rect": [
										8.0,
										408.0,
										118.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										8.0,
										408.0,
										118.0,
										20.0
									],
									"parameter_enable": 0,
									"text": "No cue selected",
									"fontsize": 10.8,
									"fontname": "Ableton Sans Small Bold",
									"textcolor": [
										0.847059,
										0.847059,
										0.847059,
										1.0
									],
									"textjustification": 0,
									"annotation_name": "Wybrany region",
									"annotation": "Pokazuje nazwę aktualnie wybranego regionu lub informację, że żaden region nie jest wybrany."
								}
							},
							{
								"box": {
									"id": "pop-name",
									"maxclass": "textedit",
									"patching_rect": [
										132.0,
										408.0,
										300.0,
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
									"fontname": "Ableton Sans Small",
									"fontsize": 9.4,
									"wordwrap": 0,
									"autoscroll": 1,
									"nosymquotes": 1,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"textcolor": [
										0.847059,
										0.847059,
										0.847059,
										1.0
									],
									"rounded": 2.0,
									"presentation": 1,
									"presentation_rect": [
										132.0,
										408.0,
										300.0,
										20.0
									],
									"parameter_enable": 0,
									"annotation_name": "Nazwa regionu",
									"annotation": "Pole nazwy wybranego regionu. Naciśnij Set name lub Enter, aby zmienić nazwę."
								}
							},
							{
								"box": {
									"id": "pop-setname",
									"maxclass": "live.text",
									"patching_rect": [
										438.0,
										408.0,
										84.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										438.0,
										408.0,
										84.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "Set name",
									"texton": "Set name",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
									"textoffcolor": [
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
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										1.0,
										0.678431,
										0.337255,
										1.0
									],
									"annotation_name": "Set name",
									"annotation": "Zmienia nazwę wybranego regionu na tekst z pola obok."
								}
							},
							{
								"box": {
									"id": "pop-inspinfo",
									"maxclass": "live.comment",
									"patching_rect": [
										532.0,
										408.0,
										460.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"presentation": 1,
									"presentation_rect": [
										532.0,
										408.0,
										460.0,
										20.0
									],
									"parameter_enable": 0,
									"text": "",
									"fontsize": 9.6,
									"fontname": "Ableton Sans Small",
									"textjustification": 2,
									"textcolor": [
										0.667,
										0.667,
										0.667,
										1.0
									],
									"annotation_name": "Informacje o regionie",
									"annotation": "Pokazuje tempo odtwarzania, czas trwania i stan odtwarzania wstecz wybranego wariantu."
								}
							},
							{
								"box": {
									"id": "pop-ps-prev",
									"maxclass": "live.text",
									"patching_rect": [
										644.0,
										470.0,
										34.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										644.0,
										470.0,
										34.0,
										22.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "<",
									"texton": "<",
									"fontname": "Ableton Sans Small",
									"fontsize": 12.0,
									"rounded": 0.0,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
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
									"annotation_name": "Poprzedni wariant",
									"annotation": "Wybiera poprzedni wariant wysokości wybranego regionu."
								}
							},
							{
								"box": {
									"id": "pop-ps-info",
									"maxclass": "textedit",
									"patching_rect": [
										684.0,
										470.0,
										256.0,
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
									"text": "Variant -",
									"readonly": 1,
									"fontname": "Ableton Sans Small",
									"fontsize": 9.4,
									"wordwrap": 0,
									"autoscroll": 1,
									"nosymquotes": 1,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"textcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"rounded": 2.0,
									"presentation": 1,
									"presentation_rect": [
										684,
										470,
										256,
										22
									],
									"parameter_enable": 0,
									"annotation_name": "Wybrany wariant",
									"annotation": "Pokazuje indeks wariantu, nutę pada, przesunięcie w półtonach i klawisz wariantu."
								}
							},
							{
								"box": {
									"id": "pop-ps-next",
									"maxclass": "live.text",
									"patching_rect": [
										946.0,
										470.0,
										38.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										946.0,
										470.0,
										38.0,
										22.0
									],
									"mode": 0,
									"appearance": 0,
									"text": ">",
									"texton": ">",
									"fontname": "Ableton Sans Small",
									"fontsize": 12.0,
									"rounded": 0.0,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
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
									"annotation_name": "Następny wariant",
									"annotation": "Wybiera następny wariant wysokości wybranego regionu."
								}
							},
							{
								"box": {
									"id": "pop-ps-add",
									"maxclass": "live.text",
									"patching_rect": [
										644.0,
										500.0,
										106.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										644.0,
										500.0,
										106.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "+ Pitch",
									"texton": "+ Pitch",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"annotation_name": "+ Pitch",
									"annotation": "Dodaje nowy wariant wysokości do wybranego regionu (maksymalnie 12 wariantów)."
								}
							},
							{
								"box": {
									"id": "pop-ps-del",
									"maxclass": "live.text",
									"patching_rect": [
										758.0,
										500.0,
										106.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										758.0,
										500.0,
										106.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "Remove",
									"texton": "Remove",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"activebgcolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bgoncolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activebgoncolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"textcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activetextcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"textoffcolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"focusbordercolor": [
										1.0,
										0.411765,
										0.498039,
										1.0
									],
									"annotation_name": "Remove",
									"annotation": "Usuwa wybrany wariant wysokości; ostatni pozostały wariant nie może zostać usunięty."
								}
							},
							{
								"box": {
									"id": "pop-ps-m12",
									"maxclass": "live.text",
									"patching_rect": [
										644.0,
										528.0,
										78.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										644.0,
										528.0,
										78.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "-12",
									"texton": "-12",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"annotation_name": "-12",
									"annotation": "Obniża wybrany wariant wysokości o 12 półtonów."
								}
							},
							{
								"box": {
									"id": "pop-ps-m1",
									"maxclass": "live.text",
									"patching_rect": [
										730.0,
										528.0,
										78.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										730.0,
										528.0,
										78.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "-1",
									"texton": "-1",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"annotation_name": "-1",
									"annotation": "Obniża wybrany wariant wysokości o 1 półton."
								}
							},
							{
								"box": {
									"id": "pop-ps-p1",
									"maxclass": "live.text",
									"patching_rect": [
										816.0,
										528.0,
										78.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										816.0,
										528.0,
										78.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "+1",
									"texton": "+1",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"annotation_name": "+1",
									"annotation": "Podnosi wybrany wariant wysokości o 1 półton."
								}
							},
							{
								"box": {
									"id": "pop-ps-p12",
									"maxclass": "live.text",
									"patching_rect": [
										902.0,
										528.0,
										78.0,
										20.0
									],
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"parameter_enable": 0,
									"presentation": 1,
									"presentation_rect": [
										902.0,
										528.0,
										78.0,
										20.0
									],
									"mode": 0,
									"appearance": 0,
									"text": "+12",
									"texton": "+12",
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"rounded": 0.0,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"activebgcolor": [
										0.114,
										0.114,
										0.114,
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
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"textoffcolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"activetextoncolor": [
										0.059,
										0.059,
										0.059,
										1.0
									],
									"bordercolor": [
										0.251,
										0.251,
										0.251,
										1.0
									],
									"focusbordercolor": [
										0.011765,
										0.764706,
										0.835294,
										1.0
									],
									"annotation_name": "+12",
									"annotation": "Podnosi wybrany wariant wysokości o 12 półtonów."
								}
							},
							{
								"box": {
									"id": "pop-ps-vinfo",
									"maxclass": "textedit",
									"patching_rect": [
										644.0,
										562.0,
										344.0,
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
									"text": "Variant keys: -",
									"readonly": 1,
									"fontname": "Ableton Sans Small",
									"fontsize": 9.0,
									"wordwrap": 0,
									"autoscroll": 1,
									"nosymquotes": 1,
									"bgcolor": [
										0.114,
										0.114,
										0.114,
										1.0
									],
									"textcolor": [
										0.667,
										0.667,
										0.667,
										1.0
									],
									"rounded": 2.0,
									"presentation": 1,
									"presentation_rect": [
										644,
										562,
										344,
										22
									],
									"parameter_enable": 0,
									"annotation_name": "Klawisze wariantów",
									"annotation": "Pokazuje klawisze MIDI wariantów oraz nuty padów regionów dostępne dla tego pliku."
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
									"id": "pop-insproute",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
										860.0,
										660.0,
										22.0
									],
									"numinlets": 1,
									"numoutlets": 7,
									"outlettype": [
										"",
										"",
										"",
										"",
										"",
										"",
										""
									],
									"text": "route title name info slotinfo variantinfo nameclear",
									"fontname": "Arial Bold",
									"fontsize": 10.0
								}
							},
							{
								"box": {
									"id": "pop-set-title",
									"maxclass": "newobj",
									"patching_rect": [
										430.0,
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
									"id": "pop-set-info",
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
									"id": "pop-set-slotinfo",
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
									"id": "pop-set-variantinfo",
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
										"pop-bg",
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
										"pop-insproute",
										0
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
										1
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
										2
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
										3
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
										4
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
										5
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
						6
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
						7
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
						1
					],
					"destination": [
						"obj-ui-reverse",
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
						"obj-ui-reverse",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-ui-reverse",
						0
					],
					"destination": [
						"obj-bg",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-insproute",
						10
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
						"obj-gain",
						0
					],
					"destination": [
						"obj-ui-gain",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-ui-gain",
						0
					],
					"destination": [
						"obj-bg",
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
						"obj-gainout",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-gainout",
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