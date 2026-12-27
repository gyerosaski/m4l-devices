{
	"patcher": {
		"fileversion": 1,
		"appversion": {
			"major": 9,
			"minor": 1,
			"revision": 4,
			"architecture": "x64",
			"modernui": 1
		},
		"rect": [
			40.0,
			60.0,
			1320.0,
			920.0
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
		"devicewidth": 1260.0,
		"description": "NeuTrautonium - reimplementacja Neumixturtrautonium (subharmonic synthesis, 3 banks of dividers via CC1, Nachbar tuning of channel 4, Osmose manual bend, SVF resonators, ADSR, S/R modulations from Osmose/Touché/CC, reverb, pitch shifter) w Max for Live",
		"digest": "",
		"tags": "",
		"style": "",
		"subpatcher_template": "",
		"title": "NeuTrautonium",
		"is_mpe": 1,
		"boxes": [
			{
				"box": {
					"background": 1,
					"border": 0,
					"filename": "neutrautonium_ui.js",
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
						180.0,
						1260.0,
						162.0
					],
					"presentation": 1,
					"presentation_rect": [
						0.0,
						0.0,
						1260.0,
						162.0
					],
					"id": "obj-1"
				}
			},
			{
				"box": {
					"id": "gen_obj",
					"maxclass": "newobj",
					"text": "gen~",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						"signal"
					],
					"patching_rect": [
						380.0,
						60.0,
						120.0,
						22.0
					],
					"patcher": {
						"fileversion": 1,
						"appversion": {
							"major": 9,
							"minor": 1,
							"revision": 4,
							"architecture": "x64",
							"modernui": 1
						},
						"classnamespace": "dsp.gen",
						"rect": [
							100.0,
							100.0,
							860.0,
							920.0
						],
						"boxes": [
							{
								"box": {
									"id": "obj-codebox",
									"maxclass": "codebox",
									"numinlets": 1,
									"numoutlets": 2,
									"outlettype": [
										"",
										""
									],
									"patching_rect": [
										60.0,
										80.0,
										700.0,
										720.0
									],
									"fontface": 0,
									"fontname": "<Monospaced>",
									"fontsize": 12.0,
									"code": "// NeuTrautonium - rdzen DSP (genexpr, gen~)\n// Clean-room reimplementacja architektury Neumixturtrautonium (SynthEdit 1.x, 2005, Rick Jelliffe)\n// na podstawie reverse engineeringu: synteza subharmoniczna (4 kanaly + oscylator pomocniczy),\n// 2 glosy (Polifonia 2 / Legato / Mono), Nachbar, wibrato z obwiednia, filtry per kanal,\n// obwiednia ADSR, pogłos, pitch shifter.\n//\n// Parametry (param objects w patcherze gen~): v1pitch/v1vel/v1gate/v1trig, v2pitch/v2vel/v2gate/v2trig,\n// mbend/mpress/mslide + 56 parametrow z UI.\n\n// --- 0. Stan (History = pamiec miedzy probkami)\nHistory p1(60), p2(60);\nHistory gprev1(0), stage1(0), env1(0), tprev1(0);\nHistory gprev2(0), stage2(0), env2(0), tprev2(0);\nHistory vph1(0), vvenv1(0), vvstage1(0);\nHistory vph2(0), vvenv2(0), vvstage2(0);\nHistory mb(0);\nHistory saft(0), scc74(0), scc1(0), scc2(0), scc4(0), scc11(0), scc16(0), scc17(0), scc18(0), scc19(0);\nHistory v1ph1(0), v1ph2(0), v1ph3(0), v1ph4(0), v1phx(0);\nHistory v2ph1(0), v2ph2(0), v2ph3(0), v2ph4(0), v2phx(0);\nHistory v1ic11(0), v1ic12(0), v1ic21(0), v1ic22(0), v1ic31(0), v1ic32(0), v1ic41(0), v1ic42(0);\nHistory v2ic11(0), v2ic12(0), v2ic21(0), v2ic22(0), v2ic31(0), v2ic32(0), v2ic41(0), v2ic42(0);\nHistory hl1(0), hl2(0), hl3(0), hl4(0), hr1(0), hr2(0), hr3(0), hr4(0);\nHistory psph(0), fl(0), fr(0);\nDelay rc1(8192);\nDelay rc2(8192);\nDelay rc3(8192);\nDelay rc4(8192);\nDelay rd1(8192);\nDelay rd2(8192);\nDelay rd3(8192);\nDelay rd4(8192);\nDelay psdL(8192);\nDelay psdR(8192);\n\n// --- 1. Wspolne: czasy, bend, ekspresja, banki, Q, panorama\nsr = samplerate;\ncg = 1;\nif (portamento > 0.05) {\n\tpm_ms = 2000 * pow(portamento / 100, 2);\n\tcg = 1 - exp(-1 / ((pm_ms / 1000) * sr));\n}\nsus = sustain / 100;\natk_ms = 2000 * pow(attack / 100, 3);\ndec_ms = 2000 * pow(decay / 100, 2);\nrel_ms = 5000 * pow(release / 100, 2.5);\nvatk_ms = 12000 * pow(vbatk / 100, 2);\nvrel_ms = 12000 * pow(vbrel / 100, 2);\n\n// Reczny bend z kontrolera (Osmose - ruch klawisza na boki): mbend = -1..1,\n// wygladzenie 1-pole ~3 ms, zakres w centach = bendr (poltony) * 100.\nmba = 1 - exp(-1 / (0.003 * sr));\nmb = mb + mba * (mbend - mb);\nbendct = mb * bendr * 100;\n\n// Ekspresja Osmose (MPE): channel pressure -> wzmocnienie, CC74 -> mnoznik filtrow.\nmsfac = pow(2, mslide - 0.5);\npgain = 0.65 + 0.35 * mpress;\n\n// Modulacje S/R: zrodla 0..1 wygladzone ~15 ms.\n// 0 = wylaczony, 1 = Osmose Press/Aftertouch, 2 = Osmose Slide (CC74), 3 = Velocity (per glos),\n// 4 = Mod Wheel (CC1), 5 = Breath (CC2), 6 = Foot pedal (CC4), 7 = Expression (CC11),\n// 8..11 = Touché dol/gora/lewo/prawo (CC16..CC19).\nmka = 1 - exp(-1 / (0.015 * sr));\nsaft = saft + mka * (mafter - saft);\nscc74 = scc74 + mka * (mcc74 - scc74);\nscc1 = scc1 + mka * (mcc1 - scc1);\nscc2 = scc2 + mka * (mcc2 - scc2);\nscc4 = scc4 + mka * (mcc4 - scc4);\nscc11 = scc11 + mka * (mcc11 - scc11);\nscc16 = scc16 + mka * (mcc16 - scc16);\nscc17 = scc17 + mka * (mcc17 - scc17);\nscc18 = scc18 + mka * (mcc18 - scc18);\nscc19 = scc19 + mka * (mcc19 - scc19);\n\nssrc = saft * (smodsrc == 1) + scc74 * (smodsrc == 2) + scc1 * (smodsrc == 4) + scc2 * (smodsrc == 5);\nssrc = ssrc + scc4 * (smodsrc == 6) + scc11 * (smodsrc == 7);\nssrc = ssrc + scc16 * (smodsrc == 8) + scc17 * (smodsrc == 9) + scc18 * (smodsrc == 10) + scc19 * (smodsrc == 11);\nrsrc = saft * (rmodsrc == 1) + scc74 * (rmodsrc == 2) + scc1 * (rmodsrc == 4) + scc2 * (rmodsrc == 5);\nrsrc = rsrc + scc4 * (rmodsrc == 6) + scc11 * (rmodsrc == 7);\nrsrc = rsrc + scc16 * (rmodsrc == 8) + scc17 * (rmodsrc == 9) + scc18 * (rmodsrc == 10) + scc19 * (rmodsrc == 11);\nsmodamt = smod / 100;\nrmodamt = rmod / 100;\n\n// Bank podzialow I/II/III (bank = 0, 1, 2) - wybor arytmetyczny maskami 0/1.\nbk0 = (bank < 0.5);\nbk1 = (bank >= 0.5) * (bank < 1.5);\nbk2 = (bank >= 1.5);\nd1 = d1a * bk0 + d1b * bk1 + d1c * bk2;\nd2 = d2a * bk0 + d2b * bk1 + d2c * bk2;\nd3 = d3a * bk0 + d3b * bk1 + d3c * bk2;\nd4 = d4a * bk0 + d4b * bk1 + d4c * bk2;\n// Nachbar: dodatkowe strojenie kanalu 4 (centy, osobno dla banku I/II/III).\nnb = nba * bk0 + nbb * bk1 + nbc * bk2;\n\nQ1 = 0.5 + (q1 / 100) * (q1 / 100) * 24;\nQ2 = 0.5 + (q2 / 100) * (q2 / 100) * 24;\nQ3 = 0.5 + (q3 / 100) * (q3 / 100) * 24;\nQ4 = 0.5 + (q4 / 100) * (q4 / 100) * 24;\n\nang1 = (pan1 / 100 + 1) * pi / 4;\nang2 = (pan2 / 100 + 1) * pi / 4;\nang3 = (pan3 / 100 + 1) * pi / 4;\nang4 = (pan4 / 100 + 1) * pi / 4;\ngL1 = (mix1 / 100) * cos(ang1);\ngR1 = (mix1 / 100) * sin(ang1);\ngL2 = (mix2 / 100) * cos(ang2);\ngR2 = (mix2 / 100) * sin(ang2);\ngL3 = (mix3 / 100) * cos(ang3);\ngR3 = (mix3 / 100) * sin(ang3);\ngL4 = (mix4 / 100) * cos(ang4);\ngR4 = (mix4 / 100) * sin(ang4);\n\n// --- 2. GLOS 1\nif ((v1trig - tprev1) * (v1trig - tprev1) > 0.25) { stage1 = 1; vvstage1 = 1; vvenv1 = 0; vph1 = 0; }\ntprev1 = v1trig;\nif (v1gate > 0.5) {\n\tif (gprev1 <= 0.5) { stage1 = 1; vvstage1 = 1; vvenv1 = 0; vph1 = 0; }\n} else {\n\tif (gprev1 > 0.5) { stage1 = 4; vvstage1 = 3; }\n}\ngprev1 = v1gate;\n// Modulacje S/R glosu 1: S Mod podnosi Sustain (do 100%), R Mod wydluza Release (do 8x).\nmvel1 = v1vel / 127;\nsv1 = (smodsrc == 3) * mvel1 + (1 - (smodsrc == 3)) * ssrc;\nrv1 = (rmodsrc == 3) * mvel1 + (1 - (rmodsrc == 3)) * rsrc;\nsus1 = sus + smodamt * sv1 * (1 - sus);\nif (sus1 > 1) { sus1 = 1; }\nrel1_ms = rel_ms * pow(2, rmodamt * rv1 * 3);\nif (stage1 == 1) {\n\tenv1 = env1 + 1 / (atk_ms / 1000 * sr + 1);\n\tif (env1 >= 1) { env1 = 1; stage1 = 2; }\n} else if (stage1 == 2) {\n\tenv1 = env1 - (1 - sus1) / (dec_ms / 1000 * sr + 1);\n\tif (env1 <= sus1) { env1 = sus1; stage1 = 3; }\n} else if (stage1 == 3) {\n\tenv1 = sus1;\n} else if (stage1 == 4) {\n\tenv1 = env1 * exp(-4.6 / (rel1_ms / 1000 * sr + 1));\n\tif (env1 < 0.00005) { env1 = 0; stage1 = 0; }\n}\nif (vvstage1 == 1) {\n\tvvenv1 = vvenv1 + 1 / (vatk_ms / 1000 * sr + 1);\n\tif (vvenv1 >= 1) { vvenv1 = 1; vvstage1 = 2; }\n} else if (vvstage1 == 2) {\n\tvvenv1 = 1;\n} else if (vvstage1 == 3) {\n\tvvenv1 = vvenv1 * exp(-4.6 / (vrel_ms / 1000 * sr + 1));\n\tif (vvenv1 < 0.00005) { vvenv1 = 0; vvstage1 = 0; }\n}\nif (portamento > 0.05) { p1 = p1 + (v1pitch - p1) * cg; } else { p1 = v1pitch; }\nvph1 = vph1 + vbrate / sr;\nif (vph1 >= 1) { vph1 = vph1 - 1; }\nvib1 = sin(twopi * vph1) * vibrato * vvenv1;\n// Temperament glosu 1: odchylka w centach (interpolacja miedzy sasiednimi stopniami)\nn1 = floor(p1);\nfr1 = p1 - n1;\nd1t = (n1 - tproot + 24) % 12;\nd1u = (d1t + 1) % 12;\no1a = (d1t == 1) * tp1 + (d1t == 2) * tp2 + (d1t == 3) * tp3;\no1a = o1a + (d1t == 4) * tp4 + (d1t == 5) * tp5 + (d1t == 6) * tp6;\no1a = o1a + (d1t == 7) * tp7 + (d1t == 8) * tp8 + (d1t == 9) * tp9;\no1a = o1a + (d1t == 10) * tp10 + (d1t == 11) * tp11;\no1b = (d1u == 1) * tp1 + (d1u == 2) * tp2 + (d1u == 3) * tp3;\no1b = o1b + (d1u == 4) * tp4 + (d1u == 5) * tp5 + (d1u == 6) * tp6;\no1b = o1b + (d1u == 7) * tp7 + (d1u == 8) * tp8 + (d1u == 9) * tp9;\no1b = o1b + (d1u == 10) * tp10 + (d1u == 11) * tp11;\ntpo1 = o1a + (o1b - o1a) * fr1;\nv1f0 = 440 * pow(2, (p1 - 69 + tpo1 / 100) / 12) * pow(2, (transpose + tune / 100 + vib1 / 100 + bendct / 100) / 12);\n\n// Kanaly subharmoniczne glosu 1 (sawtooth z polyBLEP)\nv1f1 = v1f0 / d1;\nv1ph1 = v1ph1 + v1f1 / sr;\nif (v1ph1 >= 1) { v1ph1 = v1ph1 - 1; }\nv1dt1 = v1f1 / sr;\nv1s1 = 2 * v1ph1 - 1;\nif (v1ph1 < v1dt1) { v1u1 = v1ph1 / v1dt1; v1s1 = v1s1 - (2 * v1u1 - v1u1 * v1u1 - 1); }\nelse if (v1ph1 > 1 - v1dt1) { v1u1 = (v1ph1 - 1) / v1dt1; v1s1 = v1s1 - (v1u1 * v1u1 + 2 * v1u1 + 1); }\n\nv1f2 = v1f0 / d2;\nv1ph2 = v1ph2 + v1f2 / sr;\nif (v1ph2 >= 1) { v1ph2 = v1ph2 - 1; }\nv1dt2 = v1f2 / sr;\nv1s2 = 2 * v1ph2 - 1;\nif (v1ph2 < v1dt2) { v1u2 = v1ph2 / v1dt2; v1s2 = v1s2 - (2 * v1u2 - v1u2 * v1u2 - 1); }\nelse if (v1ph2 > 1 - v1dt2) { v1u2 = (v1ph2 - 1) / v1dt2; v1s2 = v1s2 - (v1u2 * v1u2 + 2 * v1u2 + 1); }\n\nv1f3 = v1f0 / d3;\nv1ph3 = v1ph3 + v1f3 / sr;\nif (v1ph3 >= 1) { v1ph3 = v1ph3 - 1; }\nv1dt3 = v1f3 / sr;\nv1s3 = 2 * v1ph3 - 1;\nif (v1ph3 < v1dt3) { v1u3 = v1ph3 / v1dt3; v1s3 = v1s3 - (2 * v1u3 - v1u3 * v1u3 - 1); }\nelse if (v1ph3 > 1 - v1dt3) { v1u3 = (v1ph3 - 1) / v1dt3; v1s3 = v1s3 - (v1u3 * v1u3 + 2 * v1u3 + 1); }\n\nv1f4 = v1f0 / d4 * pow(2, nb / 1200);\nv1ph4 = v1ph4 + v1f4 / sr;\nif (v1ph4 >= 1) { v1ph4 = v1ph4 - 1; }\nv1dt4 = v1f4 / sr;\nv1s4 = 2 * v1ph4 - 1;\nif (v1ph4 < v1dt4) { v1u4 = v1ph4 / v1dt4; v1s4 = v1s4 - (2 * v1u4 - v1u4 * v1u4 - 1); }\nelse if (v1ph4 > 1 - v1dt4) { v1u4 = (v1ph4 - 1) / v1dt4; v1s4 = v1s4 - (v1u4 * v1u4 + 2 * v1u4 + 1); }\n\n// Oscylator pomocniczy glosu 1: ton master + dostrojenie Frequenz 0..12 ct (dudnienie/celesta)\nv1fx = v1f0 * pow(2, auxdet / 1200);\nif (v1fx > 0.49 * sr) { v1fx = 0.49 * sr; }\nv1phx = v1phx + v1fx / sr;\nif (v1phx >= 1) { v1phx = v1phx - 1; }\nv1dtx = v1fx / sr;\nv1sx = 2 * v1phx - 1;\nif (v1phx < v1dtx) { v1ux = v1phx / v1dtx; v1sx = v1sx - (2 * v1ux - v1ux * v1ux - 1); }\nelse if (v1phx > 1 - v1dtx) { v1ux = (v1phx - 1) / v1dtx; v1sx = v1sx - (v1ux * v1ux + 2 * v1ux + 1); }\nv1as = v1sx * auxmix / 100 * 0.8;\n\n// Rezonatory SVF glosu 1: fk = cf [kHz] * 1000 * (f0/440)^fol * 2^(mslide-0.5)\nv1r = v1f0 / 440;\n\nv1fk1 = cf1 * 1000 * pow(v1r, fol1) * msfac;\nif (v1fk1 > 0.45 * sr) { v1fk1 = 0.45 * sr; }\nif (v1fk1 < 20) { v1fk1 = 20; }\nv1g1 = tan(pi * v1fk1 / sr);\nv1kk1 = 1 / Q1;\nv1aa1 = 1 / (1 + v1g1 * (v1g1 + v1kk1));\nv1ab1 = v1g1 * v1aa1;\nv1ac1 = v1g1 * v1ab1;\nv1x1 = v1s1 + v1as;\nv1w1 = v1x1 - v1ic12;\nv1y1 = v1aa1 * v1ic11 + v1ab1 * v1w1;\nv1z1 = v1ic12 + v1ab1 * v1ic11 + v1ac1 * v1w1;\nv1ic11 = 2 * v1y1 - v1ic11;\nv1ic12 = 2 * v1z1 - v1ic12;\nv1bp1 = v1y1 / sqrt(Q1);\n\nv1fk2 = cf2 * 1000 * pow(v1r, fol2) * msfac;\nif (v1fk2 > 0.45 * sr) { v1fk2 = 0.45 * sr; }\nif (v1fk2 < 20) { v1fk2 = 20; }\nv1g2 = tan(pi * v1fk2 / sr);\nv1kk2 = 1 / Q2;\nv1aa2 = 1 / (1 + v1g2 * (v1g2 + v1kk2));\nv1ab2 = v1g2 * v1aa2;\nv1ac2 = v1g2 * v1ab2;\nv1x2 = v1s2 + v1as;\nv1w2 = v1x2 - v1ic22;\nv1y2 = v1aa2 * v1ic21 + v1ab2 * v1w2;\nv1z2 = v1ic22 + v1ab2 * v1ic21 + v1ac2 * v1w2;\nv1ic21 = 2 * v1y2 - v1ic21;\nv1ic22 = 2 * v1z2 - v1ic22;\nv1bp2 = v1y2 / sqrt(Q2);\n\nv1fk3 = cf3 * 1000 * pow(v1r, fol3) * msfac;\nif (v1fk3 > 0.45 * sr) { v1fk3 = 0.45 * sr; }\nif (v1fk3 < 20) { v1fk3 = 20; }\nv1g3 = tan(pi * v1fk3 / sr);\nv1kk3 = 1 / Q3;\nv1aa3 = 1 / (1 + v1g3 * (v1g3 + v1kk3));\nv1ab3 = v1g3 * v1aa3;\nv1ac3 = v1g3 * v1ab3;\nv1x3 = v1s3 + v1as;\nv1w3 = v1x3 - v1ic32;\nv1y3 = v1aa3 * v1ic31 + v1ab3 * v1w3;\nv1z3 = v1ic32 + v1ab3 * v1ic31 + v1ac3 * v1w3;\nv1ic31 = 2 * v1y3 - v1ic31;\nv1ic32 = 2 * v1z3 - v1ic32;\nv1bp3 = v1y3 / sqrt(Q3);\n\nv1fk4 = cf4 * 1000 * pow(v1r, fol4) * msfac;\nif (v1fk4 > 0.45 * sr) { v1fk4 = 0.45 * sr; }\nif (v1fk4 < 20) { v1fk4 = 20; }\nv1g4 = tan(pi * v1fk4 / sr);\nv1kk4 = 1 / Q4;\nv1aa4 = 1 / (1 + v1g4 * (v1g4 + v1kk4));\nv1ab4 = v1g4 * v1aa4;\nv1ac4 = v1g4 * v1ab4;\nv1x4 = v1s4 + v1as;\nv1w4 = v1x4 - v1ic42;\nv1y4 = v1aa4 * v1ic41 + v1ab4 * v1w4;\nv1z4 = v1ic42 + v1ab4 * v1ic41 + v1ac4 * v1w4;\nv1ic41 = 2 * v1y4 - v1ic41;\nv1ic42 = 2 * v1z4 - v1ic42;\nv1bp4 = v1y4 / sqrt(Q4);\n\nv1vg = (1 - velsens / 100) + (velsens / 100) * (v1vel / 127);\nv1amp = env1 * v1vg * 0.10;\nL1 = (v1bp1 * gL1 + v1bp2 * gL2 + v1bp3 * gL3 + v1bp4 * gL4) * v1amp;\nR1 = (v1bp1 * gR1 + v1bp2 * gR2 + v1bp3 * gR3 + v1bp4 * gR4) * v1amp;\n\n// --- 3. GLOS 2\nif ((v2trig - tprev2) * (v2trig - tprev2) > 0.25) { stage2 = 1; vvstage2 = 1; vvenv2 = 0; vph2 = 0; }\ntprev2 = v2trig;\nif (v2gate > 0.5) {\n\tif (gprev2 <= 0.5) { stage2 = 1; vvstage2 = 1; vvenv2 = 0; vph2 = 0; }\n} else {\n\tif (gprev2 > 0.5) { stage2 = 4; vvstage2 = 3; }\n}\ngprev2 = v2gate;\n// Modulacje S/R glosu 2: S Mod podnosi Sustain (do 100%), R Mod wydluza Release (do 8x).\nmvel2 = v2vel / 127;\nsv2 = (smodsrc == 3) * mvel2 + (1 - (smodsrc == 3)) * ssrc;\nrv2 = (rmodsrc == 3) * mvel2 + (1 - (rmodsrc == 3)) * rsrc;\nsus2 = sus + smodamt * sv2 * (1 - sus);\nif (sus2 > 1) { sus2 = 1; }\nrel2_ms = rel_ms * pow(2, rmodamt * rv2 * 3);\nif (stage2 == 1) {\n\tenv2 = env2 + 1 / (atk_ms / 1000 * sr + 1);\n\tif (env2 >= 1) { env2 = 1; stage2 = 2; }\n} else if (stage2 == 2) {\n\tenv2 = env2 - (1 - sus2) / (dec_ms / 1000 * sr + 1);\n\tif (env2 <= sus2) { env2 = sus2; stage2 = 3; }\n} else if (stage2 == 3) {\n\tenv2 = sus2;\n} else if (stage2 == 4) {\n\tenv2 = env2 * exp(-4.6 / (rel2_ms / 1000 * sr + 1));\n\tif (env2 < 0.00005) { env2 = 0; stage2 = 0; }\n}\nif (vvstage2 == 1) {\n\tvvenv2 = vvenv2 + 1 / (vatk_ms / 1000 * sr + 1);\n\tif (vvenv2 >= 1) { vvenv2 = 1; vvstage2 = 2; }\n} else if (vvstage2 == 2) {\n\tvvenv2 = 1;\n} else if (vvstage2 == 3) {\n\tvvenv2 = vvenv2 * exp(-4.6 / (vrel_ms / 1000 * sr + 1));\n\tif (vvenv2 < 0.00005) { vvenv2 = 0; vvstage2 = 0; }\n}\nif (portamento > 0.05) { p2 = p2 + (v2pitch - p2) * cg; } else { p2 = v2pitch; }\nvph2 = vph2 + vbrate / sr;\nif (vph2 >= 1) { vph2 = vph2 - 1; }\nvib2 = sin(twopi * vph2) * vibrato * vvenv2;\n// Temperament glosu 2: odchylka w centach (interpolacja miedzy sasiednimi stopniami)\nn2 = floor(p2);\nfr2 = p2 - n2;\nd2t = (n2 - tproot + 24) % 12;\nd2u = (d2t + 1) % 12;\no2a = (d2t == 1) * tp1 + (d2t == 2) * tp2 + (d2t == 3) * tp3;\no2a = o2a + (d2t == 4) * tp4 + (d2t == 5) * tp5 + (d2t == 6) * tp6;\no2a = o2a + (d2t == 7) * tp7 + (d2t == 8) * tp8 + (d2t == 9) * tp9;\no2a = o2a + (d2t == 10) * tp10 + (d2t == 11) * tp11;\no2b = (d2u == 1) * tp1 + (d2u == 2) * tp2 + (d2u == 3) * tp3;\no2b = o2b + (d2u == 4) * tp4 + (d2u == 5) * tp5 + (d2u == 6) * tp6;\no2b = o2b + (d2u == 7) * tp7 + (d2u == 8) * tp8 + (d2u == 9) * tp9;\no2b = o2b + (d2u == 10) * tp10 + (d2u == 11) * tp11;\ntpo2 = o2a + (o2b - o2a) * fr2;\nv2f0 = 440 * pow(2, (p2 - 69 + tpo2 / 100) / 12) * pow(2, (transpose + tune / 100 + vib2 / 100 + bendct / 100) / 12);\n\n// Kanaly subharmoniczne glosu 2 (sawtooth z polyBLEP)\nv2f1 = v2f0 / d1;\nv2ph1 = v2ph1 + v2f1 / sr;\nif (v2ph1 >= 1) { v2ph1 = v2ph1 - 1; }\nv2dt1 = v2f1 / sr;\nv2s1 = 2 * v2ph1 - 1;\nif (v2ph1 < v2dt1) { v2u1 = v2ph1 / v2dt1; v2s1 = v2s1 - (2 * v2u1 - v2u1 * v2u1 - 1); }\nelse if (v2ph1 > 1 - v2dt1) { v2u1 = (v2ph1 - 1) / v2dt1; v2s1 = v2s1 - (v2u1 * v2u1 + 2 * v2u1 + 1); }\n\nv2f2 = v2f0 / d2;\nv2ph2 = v2ph2 + v2f2 / sr;\nif (v2ph2 >= 1) { v2ph2 = v2ph2 - 1; }\nv2dt2 = v2f2 / sr;\nv2s2 = 2 * v2ph2 - 1;\nif (v2ph2 < v2dt2) { v2u2 = v2ph2 / v2dt2; v2s2 = v2s2 - (2 * v2u2 - v2u2 * v2u2 - 1); }\nelse if (v2ph2 > 1 - v2dt2) { v2u2 = (v2ph2 - 1) / v2dt2; v2s2 = v2s2 - (v2u2 * v2u2 + 2 * v2u2 + 1); }\n\nv2f3 = v2f0 / d3;\nv2ph3 = v2ph3 + v2f3 / sr;\nif (v2ph3 >= 1) { v2ph3 = v2ph3 - 1; }\nv2dt3 = v2f3 / sr;\nv2s3 = 2 * v2ph3 - 1;\nif (v2ph3 < v2dt3) { v2u3 = v2ph3 / v2dt3; v2s3 = v2s3 - (2 * v2u3 - v2u3 * v2u3 - 1); }\nelse if (v2ph3 > 1 - v2dt3) { v2u3 = (v2ph3 - 1) / v2dt3; v2s3 = v2s3 - (v2u3 * v2u3 + 2 * v2u3 + 1); }\n\nv2f4 = v2f0 / d4 * pow(2, nb / 1200);\nv2ph4 = v2ph4 + v2f4 / sr;\nif (v2ph4 >= 1) { v2ph4 = v2ph4 - 1; }\nv2dt4 = v2f4 / sr;\nv2s4 = 2 * v2ph4 - 1;\nif (v2ph4 < v2dt4) { v2u4 = v2ph4 / v2dt4; v2s4 = v2s4 - (2 * v2u4 - v2u4 * v2u4 - 1); }\nelse if (v2ph4 > 1 - v2dt4) { v2u4 = (v2ph4 - 1) / v2dt4; v2s4 = v2s4 - (v2u4 * v2u4 + 2 * v2u4 + 1); }\n\n// Oscylator pomocniczy glosu 2: ton master + dostrojenie Frequenz 0..12 ct\nv2fx = v2f0 * pow(2, auxdet / 1200);\nif (v2fx > 0.49 * sr) { v2fx = 0.49 * sr; }\nv2phx = v2phx + v2fx / sr;\nif (v2phx >= 1) { v2phx = v2phx - 1; }\nv2dtx = v2fx / sr;\nv2sx = 2 * v2phx - 1;\nif (v2phx < v2dtx) { v2ux = v2phx / v2dtx; v2sx = v2sx - (2 * v2ux - v2ux * v2ux - 1); }\nelse if (v2phx > 1 - v2dtx) { v2ux = (v2phx - 1) / v2dtx; v2sx = v2sx - (v2ux * v2ux + 2 * v2ux + 1); }\nv2as = v2sx * auxmix / 100 * 0.8;\n\n// Rezonatory SVF glosu 2\nv2r = v2f0 / 440;\n\nv2fk1 = cf1 * 1000 * pow(v2r, fol1) * msfac;\nif (v2fk1 > 0.45 * sr) { v2fk1 = 0.45 * sr; }\nif (v2fk1 < 20) { v2fk1 = 20; }\nv2g1 = tan(pi * v2fk1 / sr);\nv2kk1 = 1 / Q1;\nv2aa1 = 1 / (1 + v2g1 * (v2g1 + v2kk1));\nv2ab1 = v2g1 * v2aa1;\nv2ac1 = v2g1 * v2ab1;\nv2x1 = v2s1 + v2as;\nv2w1 = v2x1 - v2ic12;\nv2y1 = v2aa1 * v2ic11 + v2ab1 * v2w1;\nv2z1 = v2ic12 + v2ab1 * v2ic11 + v2ac1 * v2w1;\nv2ic11 = 2 * v2y1 - v2ic11;\nv2ic12 = 2 * v2z1 - v2ic12;\nv2bp1 = v2y1 / sqrt(Q1);\n\nv2fk2 = cf2 * 1000 * pow(v2r, fol2) * msfac;\nif (v2fk2 > 0.45 * sr) { v2fk2 = 0.45 * sr; }\nif (v2fk2 < 20) { v2fk2 = 20; }\nv2g2 = tan(pi * v2fk2 / sr);\nv2kk2 = 1 / Q2;\nv2aa2 = 1 / (1 + v2g2 * (v2g2 + v2kk2));\nv2ab2 = v2g2 * v2aa2;\nv2ac2 = v2g2 * v2ab2;\nv2x2 = v2s2 + v2as;\nv2w2 = v2x2 - v2ic22;\nv2y2 = v2aa2 * v2ic21 + v2ab2 * v2w2;\nv2z2 = v2ic22 + v2ab2 * v2ic21 + v2ac2 * v2w2;\nv2ic21 = 2 * v2y2 - v2ic21;\nv2ic22 = 2 * v2z2 - v2ic22;\nv2bp2 = v2y2 / sqrt(Q2);\n\nv2fk3 = cf3 * 1000 * pow(v2r, fol3) * msfac;\nif (v2fk3 > 0.45 * sr) { v2fk3 = 0.45 * sr; }\nif (v2fk3 < 20) { v2fk3 = 20; }\nv2g3 = tan(pi * v2fk3 / sr);\nv2kk3 = 1 / Q3;\nv2aa3 = 1 / (1 + v2g3 * (v2g3 + v2kk3));\nv2ab3 = v2g3 * v2aa3;\nv2ac3 = v2g3 * v2ab3;\nv2x3 = v2s3 + v2as;\nv2w3 = v2x3 - v2ic32;\nv2y3 = v2aa3 * v2ic31 + v2ab3 * v2w3;\nv2z3 = v2ic32 + v2ab3 * v2ic31 + v2ac3 * v2w3;\nv2ic31 = 2 * v2y3 - v2ic31;\nv2ic32 = 2 * v2z3 - v2ic32;\nv2bp3 = v2y3 / sqrt(Q3);\n\nv2fk4 = cf4 * 1000 * pow(v2r, fol4) * msfac;\nif (v2fk4 > 0.45 * sr) { v2fk4 = 0.45 * sr; }\nif (v2fk4 < 20) { v2fk4 = 20; }\nv2g4 = tan(pi * v2fk4 / sr);\nv2kk4 = 1 / Q4;\nv2aa4 = 1 / (1 + v2g4 * (v2g4 + v2kk4));\nv2ab4 = v2g4 * v2aa4;\nv2ac4 = v2g4 * v2ab4;\nv2x4 = v2s4 + v2as;\nv2w4 = v2x4 - v2ic42;\nv2y4 = v2aa4 * v2ic41 + v2ab4 * v2w4;\nv2z4 = v2ic42 + v2ab4 * v2ic41 + v2ac4 * v2w4;\nv2ic41 = 2 * v2y4 - v2ic41;\nv2ic42 = 2 * v2z4 - v2ic42;\nv2bp4 = v2y4 / sqrt(Q4);\n\nv2vg = (1 - velsens / 100) + (velsens / 100) * (v2vel / 127);\nv2amp = env2 * v2vg * 0.10;\nL2 = (v2bp1 * gL1 + v2bp2 * gL2 + v2bp3 * gL3 + v2bp4 * gL4) * v2amp;\nR2 = (v2bp1 * gR1 + v2bp2 * gR2 + v2bp3 * gR3 + v2bp4 * gR4) * v2amp;\n\n// --- 4. Suma glosow + channel pressure (MPE Press z Osmose)\nL = (L1 + L2) * pgain;\nR = (R1 + R2) * pgain;\n\n// --- 5. Pogłos: 4 kombinatory na strone (dlugosci w stylu Freeverb) + tlumienie\nsrs = sr / 44100;\nfb = 0.70 + revsize / 100 * 0.24;\ndamp = 0.30;\nxr = (L + R) * 0.5 * 0.03;\nc1 = rc1.read(1116 * srs);\nhl1 = c1 * (1 - damp) + hl1 * damp;\nrc1.write(xr + hl1 * fb);\nc2 = rc2.read(1188 * srs);\nhl2 = c2 * (1 - damp) + hl2 * damp;\nrc2.write(xr + hl2 * fb);\nc3 = rc3.read(1277 * srs);\nhl3 = c3 * (1 - damp) + hl3 * damp;\nrc3.write(xr + hl3 * fb);\nc4 = rc4.read(1356 * srs);\nhl4 = c4 * (1 - damp) + hl4 * damp;\nrc4.write(xr + hl4 * fb);\nd1r = rd1.read(1139 * srs);\nhr1 = d1r * (1 - damp) + hr1 * damp;\nrd1.write(xr + hr1 * fb);\nd2r = rd2.read(1211 * srs);\nhr2 = d2r * (1 - damp) + hr2 * damp;\nrd2.write(xr + hr2 * fb);\nd3r = rd3.read(1300 * srs);\nhr3 = d3r * (1 - damp) + hr3 * damp;\nrd3.write(xr + hr3 * fb);\nd4r = rd4.read(1379 * srs);\nhr4 = d4r * (1 - damp) + hr4 * damp;\nrd4.write(xr + hr4 * fb);\nrv = revmix / 100;\naccL = (c1 + c2 + c3 + c4) * rv * 0.5;\naccR = (d1r + d2r + d3r + d4r) * rv * 0.5;\nLr = L + accL;\nRr = R + accR;\n\n// --- 6. Pitch shifter: dwa okna Hanna (0.045 s), przesuniecie w semitonach\npsr = pow(2, pshift / 12);\nW = 0.045 * sr;\nincp = (1 - psr) / W;\npsph = psph + incp;\nif (psph >= 1) { psph = psph - 1; }\nif (psph < 0) { psph = psph + 1; }\np2v = psph + 0.5;\nif (p2v >= 1) { p2v = p2v - 1; }\nw1 = 0.5 - 0.5 * cos(twopi * psph);\nw2 = 0.5 - 0.5 * cos(twopi * p2v);\ndl1 = 1 + psph * W;\ndl2 = 1 + p2v * W;\npsdL.write(Lr);\npsdR.write(Rr);\nshl = psdL.read(dl1) * w1 + psdL.read(dl2) * w2;\nshr = psdR.read(dl1) * w1 + psdR.read(dl2) * w2;\nfl = fl + 0.30 * (shl - fl);\nfr = fr + 0.30 * (shr - fr);\npm = psmix / 100;\nLf = Lr + (fl - Lr) * pm;\nRf = Rr + (fr - Rr) * pm;\n\n// --- 7. Wyjscie\nlvl = level / 100 * 1.2;\nout1 = clip(Lf * lvl, -0.98, 0.98);\nout2 = clip(Rf * lvl, -0.98, 0.98);\n"
								}
							},
							{
								"box": {
									"id": "obj-in1",
									"maxclass": "newobj",
									"text": "in 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										20.0,
										40.0,
										40.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-out1",
									"maxclass": "newobj",
									"text": "out 1",
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"patching_rect": [
										100.0,
										840.0,
										44.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-out2",
									"maxclass": "newobj",
									"text": "out 2",
									"numinlets": 1,
									"numoutlets": 0,
									"outlettype": [],
									"patching_rect": [
										160.0,
										840.0,
										44.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d1a",
									"maxclass": "newobj",
									"text": "param d1a @default 1 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d1b",
									"maxclass": "newobj",
									"text": "param d1b @default 1 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d1c",
									"maxclass": "newobj",
									"text": "param d1c @default 2 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mix1",
									"maxclass": "newobj",
									"text": "param mix1 @default 70 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-pan1",
									"maxclass": "newobj",
									"text": "param pan1 @default -40 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-q1",
									"maxclass": "newobj",
									"text": "param q1 @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										10.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-cf1",
									"maxclass": "newobj",
									"text": "param cf1 @default 0.44 @min 0.05 @max 8.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-fol1",
									"maxclass": "newobj",
									"text": "param fol1 @default 1 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d2a",
									"maxclass": "newobj",
									"text": "param d2a @default 2 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d2b",
									"maxclass": "newobj",
									"text": "param d2b @default 3 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d2c",
									"maxclass": "newobj",
									"text": "param d2c @default 3 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mix2",
									"maxclass": "newobj",
									"text": "param mix2 @default 65 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										34.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-pan2",
									"maxclass": "newobj",
									"text": "param pan2 @default 40 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-q2",
									"maxclass": "newobj",
									"text": "param q2 @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-cf2",
									"maxclass": "newobj",
									"text": "param cf2 @default 0.22 @min 0.05 @max 8.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-fol2",
									"maxclass": "newobj",
									"text": "param fol2 @default 1 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d3a",
									"maxclass": "newobj",
									"text": "param d3a @default 3 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d3b",
									"maxclass": "newobj",
									"text": "param d3b @default 4 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										58.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d3c",
									"maxclass": "newobj",
									"text": "param d3c @default 5 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mix3",
									"maxclass": "newobj",
									"text": "param mix3 @default 55 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-pan3",
									"maxclass": "newobj",
									"text": "param pan3 @default -20 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-q3",
									"maxclass": "newobj",
									"text": "param q3 @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-cf3",
									"maxclass": "newobj",
									"text": "param cf3 @default 0.1467 @min 0.05 @max 8.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-fol3",
									"maxclass": "newobj",
									"text": "param fol3 @default 1 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										82.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d4a",
									"maxclass": "newobj",
									"text": "param d4a @default 4 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d4b",
									"maxclass": "newobj",
									"text": "param d4b @default 6 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-d4c",
									"maxclass": "newobj",
									"text": "param d4c @default 8 @min 1 @max 20",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mix4",
									"maxclass": "newobj",
									"text": "param mix4 @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-pan4",
									"maxclass": "newobj",
									"text": "param pan4 @default 20 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-q4",
									"maxclass": "newobj",
									"text": "param q4 @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										106.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-cf4",
									"maxclass": "newobj",
									"text": "param cf4 @default 0.11 @min 0.05 @max 8.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-fol4",
									"maxclass": "newobj",
									"text": "param fol4 @default 1 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-nba",
									"maxclass": "newobj",
									"text": "param nba @default 0 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-nbb",
									"maxclass": "newobj",
									"text": "param nbb @default 0 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-nbc",
									"maxclass": "newobj",
									"text": "param nbc @default 0 @min -100 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-auxdet",
									"maxclass": "newobj",
									"text": "param auxdet @default 4.8 @min 0 @max 12",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										130.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-auxmix",
									"maxclass": "newobj",
									"text": "param auxmix @default 0 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-transpose",
									"maxclass": "newobj",
									"text": "param transpose @default 0 @min -24 @max 24",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tune",
									"maxclass": "newobj",
									"text": "param tune @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-portamento",
									"maxclass": "newobj",
									"text": "param portamento @default 0 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-vibrato",
									"maxclass": "newobj",
									"text": "param vibrato @default 15 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-vbrate",
									"maxclass": "newobj",
									"text": "param vbrate @default 6.0 @min 2.0 @max 8.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										154.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-vbatk",
									"maxclass": "newobj",
									"text": "param vbatk @default 25 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-vbrel",
									"maxclass": "newobj",
									"text": "param vbrel @default 20 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-bendr",
									"maxclass": "newobj",
									"text": "param bendr @default 1.0 @min 0 @max 12",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-attack",
									"maxclass": "newobj",
									"text": "param attack @default 15 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-decay",
									"maxclass": "newobj",
									"text": "param decay @default 39 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-sustain",
									"maxclass": "newobj",
									"text": "param sustain @default 80 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										178.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-release",
									"maxclass": "newobj",
									"text": "param release @default 40 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-velsens",
									"maxclass": "newobj",
									"text": "param velsens @default 60 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-revmix",
									"maxclass": "newobj",
									"text": "param revmix @default 25 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-revsize",
									"maxclass": "newobj",
									"text": "param revsize @default 50 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-pshift",
									"maxclass": "newobj",
									"text": "param pshift @default 0 @min -12 @max 12",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-psmix",
									"maxclass": "newobj",
									"text": "param psmix @default 0 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										202.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-level",
									"maxclass": "newobj",
									"text": "param level @default 80 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-bank",
									"maxclass": "newobj",
									"text": "param bank @default 0 @min 0 @max 2",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp1",
									"maxclass": "newobj",
									"text": "param tp1 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp2",
									"maxclass": "newobj",
									"text": "param tp2 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp3",
									"maxclass": "newobj",
									"text": "param tp3 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp4",
									"maxclass": "newobj",
									"text": "param tp4 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										226.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp5",
									"maxclass": "newobj",
									"text": "param tp5 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp6",
									"maxclass": "newobj",
									"text": "param tp6 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp7",
									"maxclass": "newobj",
									"text": "param tp7 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp8",
									"maxclass": "newobj",
									"text": "param tp8 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp9",
									"maxclass": "newobj",
									"text": "param tp9 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp10",
									"maxclass": "newobj",
									"text": "param tp10 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										250.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tp11",
									"maxclass": "newobj",
									"text": "param tp11 @default 0 @min -50 @max 50",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-tproot",
									"maxclass": "newobj",
									"text": "param tproot @default 0 @min 0 @max 11",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-smod",
									"maxclass": "newobj",
									"text": "param smod @default 0 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-rmod",
									"maxclass": "newobj",
									"text": "param rmod @default 0 @min 0 @max 100",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-smodsrc",
									"maxclass": "newobj",
									"text": "param smodsrc @default 0 @min 0 @max 11",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-rmodsrc",
									"maxclass": "newobj",
									"text": "param rmodsrc @default 0 @min 0 @max 11",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										274.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v1pitch",
									"maxclass": "newobj",
									"text": "param v1pitch @default 60 @min 0 @max 127",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v1vel",
									"maxclass": "newobj",
									"text": "param v1vel @default 100 @min 0 @max 127",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v1gate",
									"maxclass": "newobj",
									"text": "param v1gate @default 0 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v1trig",
									"maxclass": "newobj",
									"text": "param v1trig @default 0 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v2pitch",
									"maxclass": "newobj",
									"text": "param v2pitch @default 60 @min 0 @max 127",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v2vel",
									"maxclass": "newobj",
									"text": "param v2vel @default 100 @min 0 @max 127",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										298.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v2gate",
									"maxclass": "newobj",
									"text": "param v2gate @default 0 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-v2trig",
									"maxclass": "newobj",
									"text": "param v2trig @default 0 @min 0 @max 1",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mbend",
									"maxclass": "newobj",
									"text": "param mbend @default 0.0 @min -1.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mpress",
									"maxclass": "newobj",
									"text": "param mpress @default 1.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mslide",
									"maxclass": "newobj",
									"text": "param mslide @default 0.5 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mafter",
									"maxclass": "newobj",
									"text": "param mafter @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										322.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc74",
									"maxclass": "newobj",
									"text": "param mcc74 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc1",
									"maxclass": "newobj",
									"text": "param mcc1 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc2",
									"maxclass": "newobj",
									"text": "param mcc2 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc4",
									"maxclass": "newobj",
									"text": "param mcc4 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										510.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc11",
									"maxclass": "newobj",
									"text": "param mcc11 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										660.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc16",
									"maxclass": "newobj",
									"text": "param mcc16 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										810.0,
										346.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc17",
									"maxclass": "newobj",
									"text": "param mcc17 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										60.0,
										370.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc18",
									"maxclass": "newobj",
									"text": "param mcc18 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										210.0,
										370.0,
										140.0,
										22.0
									]
								}
							},
							{
								"box": {
									"id": "obj-param-mcc19",
									"maxclass": "newobj",
									"text": "param mcc19 @default 0.0 @min 0.0 @max 1.0",
									"numinlets": 0,
									"numoutlets": 1,
									"outlettype": [
										""
									],
									"patching_rect": [
										360.0,
										370.0,
										140.0,
										22.0
									]
								}
							}
						],
						"lines": [
							{
								"patchline": {
									"source": [
										"obj-in1",
										0
									],
									"destination": [
										"obj-codebox",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"obj-codebox",
										0
									],
									"destination": [
										"obj-out1",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"obj-codebox",
										1
									],
									"destination": [
										"obj-out2",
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
					"id": "plugout_obj",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 2,
					"outlettype": [
						"signal",
						"signal"
					],
					"patching_rect": [
						600.0,
						200.0,
						70.0,
						22.0
					],
					"text": "plugout~"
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
						40.0,
						40.0,
						70.0,
						22.0
					],
					"text": "midiin"
				}
			},
			{
				"box": {
					"id": "midiparse_obj",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 8,
					"outlettype": [
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						""
					],
					"patching_rect": [
						40.0,
						80.0,
						120.0,
						22.0
					],
					"text": "midiparse @hires 1"
				}
			},
			{
				"box": {
					"id": "osmose_js",
					"maxclass": "newobj",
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
					"patching_rect": [
						190.0,
						40.0,
						120.0,
						22.0
					],
					"text": "js osmose_mpe.js"
				}
			},
			{
				"box": {
					"id": "prepend_mbend",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						190.0,
						70.0,
						110.0,
						22.0
					],
					"text": "prepend mbend"
				}
			},
			{
				"box": {
					"id": "prepend_mpress",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						190.0,
						100.0,
						110.0,
						22.0
					],
					"text": "prepend mpress"
				}
			},
			{
				"box": {
					"id": "prepend_mslide",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						190.0,
						130.0,
						110.0,
						22.0
					],
					"text": "prepend mslide"
				}
			},
			{
				"box": {
					"id": "prepend_mafter",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						40.0,
						110.0,
						22.0
					],
					"text": "prepend mafter"
				}
			},
			{
				"box": {
					"id": "prepend_mcc74",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						66.0,
						110.0,
						22.0
					],
					"text": "prepend mcc74"
				}
			},
			{
				"box": {
					"id": "prepend_mcc1",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						92.0,
						110.0,
						22.0
					],
					"text": "prepend mcc1"
				}
			},
			{
				"box": {
					"id": "prepend_mcc2",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						118.0,
						110.0,
						22.0
					],
					"text": "prepend mcc2"
				}
			},
			{
				"box": {
					"id": "prepend_mcc4",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						144.0,
						110.0,
						22.0
					],
					"text": "prepend mcc4"
				}
			},
			{
				"box": {
					"id": "prepend_mcc11",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						170.0,
						110.0,
						22.0
					],
					"text": "prepend mcc11"
				}
			},
			{
				"box": {
					"id": "prepend_mcc16",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						196.0,
						110.0,
						22.0
					],
					"text": "prepend mcc16"
				}
			},
			{
				"box": {
					"id": "prepend_mcc17",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						222.0,
						110.0,
						22.0
					],
					"text": "prepend mcc17"
				}
			},
			{
				"box": {
					"id": "prepend_mcc18",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						248.0,
						110.0,
						22.0
					],
					"text": "prepend mcc18"
				}
			},
			{
				"box": {
					"id": "prepend_mcc19",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						330.0,
						274.0,
						110.0,
						22.0
					],
					"text": "prepend mcc19"
				}
			},
			{
				"box": {
					"id": "poly_js",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"patching_rect": [
						40.0,
						120.0,
						120.0,
						22.0
					],
					"text": "js poly_voices.js"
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
						640.0,
						20.0,
						110.0,
						22.0
					],
					"text": "live.thisdevice"
				}
			},
			{
				"box": {
					"id": "thispatcher_obj",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1180.0,
						700.0,
						90.0,
						22.0
					],
					"text": "thispatcher"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 1, bank I",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 1 w banku I. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-23",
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
						30.0,
						560.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						32.0,
						22.0,
						58.0,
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
							"parameter_longname": "Kanał 1 Podział Bank I",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 0,
							"parameter_shortname": "K1 Podz I",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d1a"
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
						30.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d1a"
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
						30.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 1, bank II",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 1 w banku II. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-29",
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
						110.0,
						560.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						32.0,
						42.0,
						58.0,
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
							"parameter_longname": "Kanał 1 Podział Bank II",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 1,
							"parameter_shortname": "K1 Podz II",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d1b"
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
						88.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d1b"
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
						88.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 1, bank III",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 1 w banku III. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-35",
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
						190.0,
						560.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						32.0,
						62.0,
						58.0,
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
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 1 Podział Bank III",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 2,
							"parameter_shortname": "K1 Podz III",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d1c"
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
						146.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d1c"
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
						146.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom kanału 1",
					"annotation": "Ustawia poziom kanału 1 w miksie. Wartość zero wycisza kanał, a sto procent podaje go z pełnym poziomem.",
					"id": "obj-41",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						204.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						92.0,
						32.0,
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
							"parameter_longname": "Kanał 1 Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 3,
							"parameter_shortname": "K1 Mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "mix1"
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
						204.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend mix1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Panorama kanału 1",
					"annotation": "Ustawia położenie kanału 1 w polu stereo. Wartości ujemne przesuwają dźwięk w lewo, a dodatnie w prawo.",
					"id": "obj-45",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						262.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						138.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								-40
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 1 Panorama",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 4,
							"parameter_shortname": "K1 Pan",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "pan1"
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
						262.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend pan1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Rezonans kanału 1",
					"annotation": "Ustawia dobroć rezonatora SVF kanału 1. Większa wartość zawęża pasmo rezonansu i mocniej podkreśla składową subharmoniczną.",
					"id": "obj-49",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						320.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						128.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 1 Rezonans",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 5,
							"parameter_shortname": "K1 Q",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "q1"
				}
			},
			{
				"box": {
					"id": "obj-51",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						320.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend q1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Częstotliwość filtra kanału 1",
					"annotation": "Ustawia częstotliwość filtra kanału 1 w kHz. W trybie Formant jest to stała częstotliwość środkowa, a w trybie Follow częstotliwość odniesienia dla tonu A4, która podąża za wysokością dźwięku.",
					"id": "obj-53",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						378.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						64.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0.44
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 1 Częstotliwość filtra",
							"parameter_modmode": 0,
							"parameter_mmin": 0.05,
							"parameter_mmax": 8.0,
							"parameter_order": 6,
							"parameter_shortname": "K1 Częst.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "cf1"
				}
			},
			{
				"box": {
					"id": "obj-55",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						378.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend cf1"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb filtra kanału 1",
					"annotation": "Przełącza filtr kanału 1 między trybem Follow (filtr podąża za wysokością dźwięku) a trybem Formant (stała częstotliwość środkowa).",
					"id": "obj-57",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"parameter_enable": 1,
					"patching_rect": [
						436.0,
						830.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						209.0,
						81.0,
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
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 2.0,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 1 Follow",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 7,
							"parameter_shortname": "K1 Follow",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "fol1"
				}
			},
			{
				"box": {
					"id": "obj-59",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend fol1"
				}
			},
			{
				"box": {
					"id": "toggle_ov_fol1",
					"maxclass": "message",
					"text": "outputvalue",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						790.0,
						70.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 2, bank I",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 2 w banku I. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-62",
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
						670.0,
						560.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						214.0,
						22.0,
						58.0,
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
							"parameter_longname": "Kanał 2 Podział Bank I",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 8,
							"parameter_shortname": "K2 Podz I",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d2a"
				}
			},
			{
				"box": {
					"id": "obj-64",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d2a"
				}
			},
			{
				"box": {
					"id": "obj-66",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 2, bank II",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 2 w banku II. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-68",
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
						750.0,
						560.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						214.0,
						42.0,
						58.0,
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
							"parameter_longname": "Kanał 2 Podział Bank II",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 9,
							"parameter_shortname": "K2 Podz II",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d2b"
				}
			},
			{
				"box": {
					"id": "obj-70",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d2b"
				}
			},
			{
				"box": {
					"id": "obj-72",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 2, bank III",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 2 w banku III. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-74",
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
						30.0,
						600.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						214.0,
						62.0,
						58.0,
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
							"parameter_longname": "Kanał 2 Podział Bank III",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 10,
							"parameter_shortname": "K2 Podz III",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d2c"
				}
			},
			{
				"box": {
					"id": "obj-76",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend d2c"
				}
			},
			{
				"box": {
					"id": "obj-78",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom kanału 2",
					"annotation": "Ustawia poziom kanału 2 w miksie. Wartość zero wycisza kanał, a sto procent podaje go z pełnym poziomem.",
					"id": "obj-80",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						668.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						274.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								65
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 2 Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 11,
							"parameter_shortname": "K2 Mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "mix2"
				}
			},
			{
				"box": {
					"id": "obj-82",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						668.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend mix2"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Panorama kanału 2",
					"annotation": "Ustawia położenie kanału 2 w polu stereo. Wartości ujemne przesuwają dźwięk w lewo, a dodatnie w prawo.",
					"id": "obj-84",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						726.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						320.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								40
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 2 Panorama",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 12,
							"parameter_shortname": "K2 Pan",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "pan2"
				}
			},
			{
				"box": {
					"id": "obj-86",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						726.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend pan2"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Rezonans kanału 2",
					"annotation": "Ustawia dobroć rezonatora SVF kanału 2. Większa wartość zawęża pasmo rezonansu i mocniej podkreśla składową subharmoniczną.",
					"id": "obj-88",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						784.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						396.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 2 Rezonans",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 13,
							"parameter_shortname": "K2 Q",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "q2"
				}
			},
			{
				"box": {
					"id": "obj-90",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						784.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend q2"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Częstotliwość filtra kanału 2",
					"annotation": "Ustawia częstotliwość filtra kanału 2 w kHz. W trybie Formant jest to stała częstotliwość środkowa, a w trybie Follow częstotliwość odniesienia dla tonu A4, która podąża za wysokością dźwięku.",
					"id": "obj-92",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						842.0,
						300.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						332.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0.22
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 2 Częstotliwość filtra",
							"parameter_modmode": 0,
							"parameter_mmin": 0.05,
							"parameter_mmax": 8.0,
							"parameter_order": 14,
							"parameter_shortname": "K2 Częst.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "cf2"
				}
			},
			{
				"box": {
					"id": "obj-94",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						842.0,
						700.0,
						100.0,
						22.0
					],
					"text": "prepend cf2"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb filtra kanału 2",
					"annotation": "Przełącza filtr kanału 2 między trybem Follow (filtr podąża za wysokością dźwięku) a trybem Formant (stała częstotliwość środkowa).",
					"id": "obj-96",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"parameter_enable": 1,
					"patching_rect": [
						30.0,
						862.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						477.0,
						81.0,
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
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 2.0,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 2 Follow",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 15,
							"parameter_shortname": "K2 Follow",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "fol2"
				}
			},
			{
				"box": {
					"id": "obj-98",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						30.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend fol2"
				}
			},
			{
				"box": {
					"id": "toggle_ov_fol2",
					"maxclass": "message",
					"text": "outputvalue",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						30.0,
						820.0,
						70.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 3, bank I",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 3 w banku I. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-101",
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
						510.0,
						600.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						396.0,
						22.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
							"parameter_longname": "Kanał 3 Podział Bank I",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 16,
							"parameter_shortname": "K3 Podz I",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d3a"
				}
			},
			{
				"box": {
					"id": "obj-103",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d3a"
				}
			},
			{
				"box": {
					"id": "obj-105",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 3, bank II",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 3 w banku II. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-107",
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
						590.0,
						600.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						396.0,
						42.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
								3
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Podział Bank II",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 17,
							"parameter_shortname": "K3 Podz II",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d3b"
				}
			},
			{
				"box": {
					"id": "obj-109",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						146.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d3b"
				}
			},
			{
				"box": {
					"id": "obj-111",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						146.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 3, bank III",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 3 w banku III. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-113",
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
						670.0,
						600.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						396.0,
						62.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
								4
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Podział Bank III",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 18,
							"parameter_shortname": "K3 Podz III",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d3c"
				}
			},
			{
				"box": {
					"id": "obj-115",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						204.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d3c"
				}
			},
			{
				"box": {
					"id": "obj-117",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						204.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom kanału 3",
					"annotation": "Ustawia poziom kanału 3 w miksie. Wartość zero wycisza kanał, a sto procent podaje go z pełnym poziomem.",
					"id": "obj-119",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						262.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						456.0,
						32.0,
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
							"parameter_longname": "Kanał 3 Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 19,
							"parameter_shortname": "K3 Mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "mix3"
				}
			},
			{
				"box": {
					"id": "obj-121",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						262.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend mix3"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Panorama kanału 3",
					"annotation": "Ustawia położenie kanału 3 w polu stereo. Wartości ujemne przesuwają dźwięk w lewo, a dodatnie w prawo.",
					"id": "obj-123",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						320.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						502.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								-20
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Panorama",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 20,
							"parameter_shortname": "K3 Pan",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "pan3"
				}
			},
			{
				"box": {
					"id": "obj-125",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						320.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend pan3"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Rezonans kanału 3",
					"annotation": "Ustawia dobroć rezonatora SVF kanału 3. Większa wartość zawęża pasmo rezonansu i mocniej podkreśla składową subharmoniczną.",
					"id": "obj-127",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						378.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						664.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Rezonans",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 21,
							"parameter_shortname": "K3 Q",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "q3"
				}
			},
			{
				"box": {
					"id": "obj-129",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						378.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend q3"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Częstotliwość filtra kanału 3",
					"annotation": "Ustawia częstotliwość filtra kanału 3 w kHz. W trybie Formant jest to stała częstotliwość środkowa, a w trybie Follow częstotliwość odniesienia dla tonu A4, która podąża za wysokością dźwięku.",
					"id": "obj-131",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						436.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						600.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0.1467
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Częstotliwość filtra",
							"parameter_modmode": 0,
							"parameter_mmin": 0.05,
							"parameter_mmax": 8.0,
							"parameter_order": 22,
							"parameter_shortname": "K3 Częst.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "cf3"
				}
			},
			{
				"box": {
					"id": "obj-133",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend cf3"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb filtra kanału 3",
					"annotation": "Przełącza filtr kanału 3 między trybem Follow (filtr podąża za wysokością dźwięku) a trybem Formant (stała częstotliwość środkowa).",
					"id": "obj-135",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"parameter_enable": 1,
					"patching_rect": [
						494.0,
						862.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						745.0,
						81.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activebgoncolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 2.0,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 3 Follow",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 23,
							"parameter_shortname": "K3 Follow",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "fol3"
				}
			},
			{
				"box": {
					"id": "obj-137",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend fol3"
				}
			},
			{
				"box": {
					"id": "toggle_ov_fol3",
					"maxclass": "message",
					"text": "outputvalue",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						820.0,
						70.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 4, bank I",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 4 w banku I. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-140",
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
						350.0,
						640.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						578.0,
						22.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
								3
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Podział Bank I",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 24,
							"parameter_shortname": "K4 Podz I",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d4a"
				}
			},
			{
				"box": {
					"id": "obj-142",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d4a"
				}
			},
			{
				"box": {
					"id": "obj-144",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 4, bank II",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 4 w banku II. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-146",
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
						430.0,
						640.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						578.0,
						42.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
								5
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Podział Bank II",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 25,
							"parameter_shortname": "K4 Podz II",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d4b"
				}
			},
			{
				"box": {
					"id": "obj-148",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d4b"
				}
			},
			{
				"box": {
					"id": "obj-150",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Podział kanału 4, bank III",
					"annotation": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału 4 w banku III. Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank.",
					"id": "obj-152",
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
						510.0,
						640.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						578.0,
						62.0,
						58.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"tricolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"hltcolor": [
						0.666667,
						0.666667,
						0.666667,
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
								7
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Podział Bank III",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 19,
							"parameter_order": 26,
							"parameter_shortname": "K4 Podz III",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"1:1",
								"1:2",
								"1:3",
								"1:4",
								"1:5",
								"1:6",
								"1:7",
								"1:8",
								"1:9",
								"1:10",
								"1:11",
								"1:12",
								"1:13",
								"1:14",
								"1:15",
								"1:16",
								"1:17",
								"1:18",
								"1:19",
								"1:20"
							]
						}
					},
					"varname": "d4c"
				}
			},
			{
				"box": {
					"id": "obj-154",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						668.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend d4c"
				}
			},
			{
				"box": {
					"id": "obj-156",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						668.0,
						790.0,
						40.0,
						22.0
					],
					"text": "+ 1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom kanału 4",
					"annotation": "Ustawia poziom kanału 4 w miksie. Wartość zero wycisza kanał, a sto procent podaje go z pełnym poziomem.",
					"id": "obj-158",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						726.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						638.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 27,
							"parameter_shortname": "K4 Mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "mix4"
				}
			},
			{
				"box": {
					"id": "obj-160",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						726.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend mix4"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Panorama kanału 4",
					"annotation": "Ustawia położenie kanału 4 w polu stereo. Wartości ujemne przesuwają dźwięk w lewo, a dodatnie w prawo.",
					"id": "obj-162",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						784.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						684.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								20
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Panorama",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 28,
							"parameter_shortname": "K4 Pan",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "pan4"
				}
			},
			{
				"box": {
					"id": "obj-164",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						784.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend pan4"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Rezonans kanału 4",
					"annotation": "Ustawia dobroć rezonatora SVF kanału 4. Większa wartość zawęża pasmo rezonansu i mocniej podkreśla składową subharmoniczną.",
					"id": "obj-166",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						842.0,
						362.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						932.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Rezonans",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 29,
							"parameter_shortname": "K4 Q",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "q4"
				}
			},
			{
				"box": {
					"id": "obj-168",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						842.0,
						730.0,
						100.0,
						22.0
					],
					"text": "prepend q4"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Częstotliwość filtra kanału 4",
					"annotation": "Ustawia częstotliwość filtra kanału 4 w kHz. W trybie Formant jest to stała częstotliwość środkowa, a w trybie Follow częstotliwość odniesienia dla tonu A4, która podąża za wysokością dźwięku.",
					"id": "obj-170",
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
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						868.0,
						70.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								0.11
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Częstotliwość filtra",
							"parameter_modmode": 0,
							"parameter_mmin": 0.05,
							"parameter_mmax": 8.0,
							"parameter_order": 30,
							"parameter_shortname": "K4 Częst.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "cf4"
				}
			},
			{
				"box": {
					"id": "obj-172",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						30.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend cf4"
				}
			},
			{
				"box": {
					"annotation_name": "Tryb filtra kanału 4",
					"annotation": "Przełącza filtr kanału 4 między trybem Follow (filtr podąża za wysokością dźwięku) a trybem Formant (stała częstotliwość środkowa).",
					"id": "obj-174",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"parameter_enable": 1,
					"patching_rect": [
						88.0,
						894.0,
						22.0,
						22.0
					],
					"presentation": 1,
					"presentation_rect": [
						1013.0,
						81.0,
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
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activebgoncolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"bordercolor": [
						0.247,
						0.247,
						0.247,
						1.0
					],
					"focusbordercolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"textcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 2.0,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								1
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Kanał 4 Follow",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 1,
							"parameter_order": 31,
							"parameter_shortname": "K4 Follow",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"off",
								"on"
							]
						}
					},
					"varname": "fol4"
				}
			},
			{
				"box": {
					"id": "obj-176",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend fol4"
				}
			},
			{
				"box": {
					"id": "toggle_ov_fol4",
					"maxclass": "message",
					"text": "outputvalue",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						850.0,
						70.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Nachbar kanału 4, bank I",
					"annotation": "Dostraja oscylator kanału 4 w banku I do tonów sąsiednich wokół podziału subharmonicznego. Wartość podaje przesunięcie w centach; zero oznacza dokładny podział.",
					"id": "obj-179",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						146.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						820.0,
						32.0,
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
							"parameter_longname": "Nachbar Bank I (kanał 4)",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 32,
							"parameter_shortname": "Nachbar I",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "nba"
				}
			},
			{
				"box": {
					"id": "obj-181",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						146.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend nba"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Nachbar kanału 4, bank II",
					"annotation": "Dostraja oscylator kanału 4 w banku II do tonów sąsiednich wokół podziału subharmonicznego. Wartość podaje przesunięcie w centach; zero oznacza dokładny podział.",
					"id": "obj-183",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						204.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						866.0,
						32.0,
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
							"parameter_longname": "Nachbar Bank II (kanał 4)",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 33,
							"parameter_shortname": "Nachbar II",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "nbb"
				}
			},
			{
				"box": {
					"id": "obj-185",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						204.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend nbb"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Nachbar kanału 4, bank III",
					"annotation": "Dostraja oscylator kanału 4 w banku III do tonów sąsiednich wokół podziału subharmonicznego. Wartość podaje przesunięcie w centach; zero oznacza dokładny podział.",
					"id": "obj-187",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						262.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						912.0,
						32.0,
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
							"parameter_longname": "Nachbar Bank III (kanał 4)",
							"parameter_modmode": 0,
							"parameter_mmin": -100,
							"parameter_mmax": 100,
							"parameter_order": 34,
							"parameter_shortname": "Nachbar III",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "nbc"
				}
			},
			{
				"box": {
					"id": "obj-189",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						262.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend nbc"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Oscylator pomocniczy — Frequenz",
					"annotation": "Dostraja oscylator pomocniczy względem tonu podstawowego w centach (zakres oryginału 0–12 ct, domyślnie 4,8 ct). Oscylator podąża za tonem i przy zmieszaniu z rezonatorami daje wolne dudnienie oraz efekt celesty.",
					"id": "obj-191",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						320.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						989.0,
						32.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								4.8
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Oscylator pomocniczy Frequenz",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 12,
							"parameter_order": 35,
							"parameter_shortname": "Aux Frequenz",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "auxdet"
				}
			},
			{
				"box": {
					"id": "obj-193",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						320.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend auxdet"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom oscylatora pomocniczego",
					"annotation": "Ustawia poziom oscylatora pomocniczego podawanego do wszystkich rezonatorów. Przy zerze oscylator jest niesłyszalny i słychać wyłącznie generatory subharmoniczne.",
					"id": "obj-195",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						378.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						1035.0,
						32.0,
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
							"parameter_longname": "Oscylator pomocniczy Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 36,
							"parameter_shortname": "Aux Mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.411765,
						0.498039,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "auxmix"
				}
			},
			{
				"box": {
					"id": "obj-197",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						378.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend auxmix"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Transpozycja",
					"annotation": "Przesuwa wysokość dźwięku w semitonach. Wartość zero pozostawia nuty MIDI na ich pierwotnej wysokości.",
					"id": "obj-199",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						436.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						13.0,
						110.0,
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
							"parameter_longname": "Transpozycja",
							"parameter_modmode": 0,
							"parameter_mmin": -24,
							"parameter_mmax": 24,
							"parameter_order": 37,
							"parameter_shortname": "Transp.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "transpose"
				}
			},
			{
				"box": {
					"id": "obj-201",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend transpose"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Strojenie precyzyjne",
					"annotation": "Dostraja wysokość dźwięku w centach. Sto centów odpowiada dokładnie jednemu semitonowi.",
					"id": "obj-203",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						494.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						59.0,
						110.0,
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
							"parameter_longname": "Strojenie precyzyjne",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 38,
							"parameter_shortname": "Tune",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tune"
				}
			},
			{
				"box": {
					"id": "obj-205",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend tune"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Portamento",
					"annotation": "Ustawia czas płynnego przejścia między nutami w procentach skali od zera do dwóch sekund. Przy zerze wysokość zmienia się natychmiast.",
					"id": "obj-207",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						552.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						105.0,
						110.0,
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
							"parameter_longname": "Portamento",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 39,
							"parameter_shortname": "Portam.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.666667,
						0.666667,
						0.666667,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "portamento"
				}
			},
			{
				"box": {
					"id": "obj-209",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend portamento"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Głębokość wibrata",
					"annotation": "Ustawia głębokość automatycznego wibrata w centach. Wibrato ma opóźnione wejście: po naciśnięciu nuty jego głębokość narasta przez czas Atak i wygasa przez Release.",
					"id": "obj-211",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						610.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						244.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								15
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Głębokość wibrata",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 40,
							"parameter_shortname": "Wibrato",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "vibrato"
				}
			},
			{
				"box": {
					"id": "obj-213",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend vibrato"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Tempo wibrata",
					"annotation": "Ustawia częstotliwość LFO wibrata automatycznego w hercach, od 2 do 8 Hz. Oryginalny lfOscillator miał zakres 2–8 Hz; domyślnie 6,0 Hz (wartość startowa 0,006).",
					"id": "obj-215",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						668.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						294.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								6.0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Wibrato Tempo",
							"parameter_modmode": 0,
							"parameter_mmin": 2.0,
							"parameter_mmax": 8.0,
							"parameter_order": 41,
							"parameter_shortname": "Wibr. tempo",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "vbrate"
				}
			},
			{
				"box": {
					"id": "obj-217",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						668.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend vbrate"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Atak wibrata (opóźnienie)",
					"annotation": "Ustawia czas narastania głębokości wibrata po naciśnięciu nuty w procentach skali do dwunastu sekund. Wibrato wchodzi stopniowo i dopiero po tym czasie osiąga pełną głębokość.",
					"id": "obj-219",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						726.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						344.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								25
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Wibrato Atak",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 42,
							"parameter_shortname": "Wibr. atak",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "vbatk"
				}
			},
			{
				"box": {
					"id": "obj-221",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						726.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend vbatk"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Wygaszanie wibrata",
					"annotation": "Ustawia czas wygaszania wibrata po puszczeniu nuty w procentach skali do dwunastu sekund. Dłuższa wartość pozwala wibratu płynnie zaniknąć wraz z wybrzmiewaniem dźwięku.",
					"id": "obj-223",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						784.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						394.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								20
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Wibrato Release",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 43,
							"parameter_shortname": "Wibr. rel.",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "vbrel"
				}
			},
			{
				"box": {
					"id": "obj-225",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						784.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend vbrel"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Zakres ręcznego zgięcia (Osmose)",
					"annotation": "Ustawia, o ile półtonów zmienia się wysokość przy pełnym wychyleniu klawisza Osmose na bok. Ruch klawisza na boki wysyła pitch bend MIDI, który moduluje wysokość wszystkich kanałów. Przy wartości 1,00 st delikatne bujanie klawiszem daje wibrato; zero wyłącza ręczny bend.",
					"id": "obj-227",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						842.0,
						424.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						966.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Osmose Zakres zgięcia",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 12,
							"parameter_order": 44,
							"parameter_shortname": "Zgięcie",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "bendr"
				}
			},
			{
				"box": {
					"id": "obj-229",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						842.0,
						760.0,
						100.0,
						22.0
					],
					"text": "prepend bendr"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Atak obwiedni",
					"annotation": "Ustawia czas narastania obwiedni perkusyjnej w procentach skali do dwóch sekund. Skala jest nieliniowa, więc małe wartości dają bardzo krótki, szarpnięty atak trautonium.",
					"id": "obj-231",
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
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						471.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								15
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Obwiednia Atak",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 45,
							"parameter_shortname": "Atak",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "attack"
				}
			},
			{
				"box": {
					"id": "obj-233",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						30.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend attack"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Decay obwiedni",
					"annotation": "Ustawia czas opadania obwiedni od wartości szczytowej do poziomu podtrzymania w procentach skali do dwóch sekund.",
					"id": "obj-235",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						88.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						517.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								39
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Obwiednia Decay",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 46,
							"parameter_shortname": "Decay",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "decay"
				}
			},
			{
				"box": {
					"id": "obj-237",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend decay"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom podtrzymania",
					"annotation": "Ustawia poziom obwiedni utrzymywany przez czas trzymania nuty w procentach wartości szczytowej.",
					"id": "obj-239",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						146.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						563.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								80
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Obwiednia Podtrzymanie",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 47,
							"parameter_shortname": "Sustain",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "sustain"
				}
			},
			{
				"box": {
					"id": "obj-241",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						146.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend sustain"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Wygaszenie obwiedni",
					"annotation": "Ustawia czas wygaszania obwiedni po puszczeniu nuty w procentach skali do pięciu sekund. Dłuższe wartości dają płynny, długi ogon.",
					"id": "obj-243",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						204.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						609.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								40
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Obwiednia Wygaszenie",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 48,
							"parameter_shortname": "Release",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "release"
				}
			},
			{
				"box": {
					"id": "obj-245",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						204.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend release"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Czułość na velocity",
					"annotation": "Ustawia wpływ siły nacisku klawisza na głośność. Przy zerze velocity nie ma wpływu na głośność dźwięku.",
					"id": "obj-247",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						262.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						655.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								60
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Czułość na velocity",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 49,
							"parameter_shortname": "Velocity",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						1.0,
						0.678431,
						0.337255,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "velsens"
				}
			},
			{
				"box": {
					"id": "obj-249",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						262.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend velsens"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom pogłosu",
					"annotation": "Ustawia ilość sygnału pogłosu w miksie wyjściowym. Przy zerze pogłos jest całkowicie wytłumiony.",
					"id": "obj-251",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						320.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						713.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								25
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Pogłos Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 50,
							"parameter_shortname": "Pogłos",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "revmix"
				}
			},
			{
				"box": {
					"id": "obj-253",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						320.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend revmix"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Rozmiar pogłosu",
					"annotation": "Ustawia czas wybrzmiewania pogłosu przez wydłużenie sprzężenia kombinatorów. Większa wartość daje dłuższy ogon.",
					"id": "obj-255",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						378.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						759.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								50
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Pogłos Rozmiar",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 51,
							"parameter_shortname": "Rozmiar",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "revsize"
				}
			},
			{
				"box": {
					"id": "obj-257",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						378.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend revsize"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Przesunięcie wysokości",
					"annotation": "Ustawia przesunięcie wysokości dźwięku w pitch shifterze w semitonach. Wartość zero nie zmienia wysokości.",
					"id": "obj-259",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						436.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						809.0,
						110.0,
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
							"parameter_longname": "Pitch shifter Przesunięcie",
							"parameter_modmode": 0,
							"parameter_mmin": -12,
							"parameter_mmax": 12,
							"parameter_order": 52,
							"parameter_shortname": "Shift",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "pshift"
				}
			},
			{
				"box": {
					"id": "obj-261",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend pshift"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom pitch shiftera",
					"annotation": "Ustawia udział przesuniętego sygnału w wyjściu. Przy zerze słychać wyłącznie sygnał suchy.",
					"id": "obj-263",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						494.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						855.0,
						110.0,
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
							"parameter_longname": "Pitch shifter Poziom",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 53,
							"parameter_shortname": "Pitch mix",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "psmix"
				}
			},
			{
				"box": {
					"id": "obj-265",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend psmix"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Poziom wyjściowy",
					"annotation": "Ustawia ogólny poziom głośności urządzenia. Wartość sto procent odpowiada poziomowi nominalnemu.",
					"id": "obj-267",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						552.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						906.0,
						110.0,
						44.0,
						44.0
					],
					"saved_attribute_attributes": {
						"tricolor": {
							"expression": ""
						},
						"valueof": {
							"parameter_initial": [
								80
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Poziom wyjściowy",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 54,
							"parameter_shortname": "Poziom",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "level"
				}
			},
			{
				"box": {
					"id": "obj-269",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend level"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Bank podziałów",
					"annotation": "Wybiera aktywny bank podziałów oscylatorów subharmonicznych: I, II lub III. Bank można też przełączać kółkiem modulacji MIDI (CC1), które zakresem obrotu wybiera jeden z trzech banków.",
					"id": "obj-271",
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
						430.0,
						760.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						1144.0,
						112.0,
						96.0,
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
							"parameter_longname": "Bank",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 2,
							"parameter_order": 55,
							"parameter_shortname": "Bank",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Bank I",
								"Bank II",
								"Bank III"
							]
						}
					},
					"varname": "bank"
				}
			},
			{
				"box": {
					"id": "obj-273",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						610.0,
						850.0,
						100.0,
						22.0
					],
					"text": "prepend bank"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Preset wibrata I/II/III",
					"annotation": "Wczytuje jeden z trzech presetów wibrata: I (delikatne), II (śpiewne), III (dramatyczne). Wybór ustawia głębokość, tempo, atak i release wibrata; wartości można dalej dostrajać gałkami.",
					"id": "obj-275",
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
						510.0,
						760.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						164.0,
						122.0,
						58.0,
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Wibrato Preset",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 2,
							"parameter_order": 56,
							"parameter_shortname": "Wibr. preset",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"I",
								"II",
								"III"
							]
						}
					},
					"varname": "vibsel"
				}
			},
			{
				"box": {
					"id": "vibsel_select",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 3,
					"outlettype": [
						"",
						"",
						""
					],
					"patching_rect": [
						700.0,
						560.0,
						90.0,
						22.0
					],
					"text": "select 0 1 2"
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vibrato_0",
					"maxclass": "message",
					"text": "15",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						700.0,
						600.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrate_0",
					"maxclass": "message",
					"text": "6.0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						760.0,
						600.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbatk_0",
					"maxclass": "message",
					"text": "25",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						600.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrel_0",
					"maxclass": "message",
					"text": "20",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						880.0,
						600.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vibrato_1",
					"maxclass": "message",
					"text": "35",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						700.0,
						628.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrate_1",
					"maxclass": "message",
					"text": "5.8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						760.0,
						628.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbatk_1",
					"maxclass": "message",
					"text": "32",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						628.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrel_1",
					"maxclass": "message",
					"text": "25",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						880.0,
						628.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vibrato_2",
					"maxclass": "message",
					"text": "60",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						700.0,
						656.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrate_2",
					"maxclass": "message",
					"text": "6.5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						760.0,
						656.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbatk_2",
					"maxclass": "message",
					"text": "40",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						656.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "vibsel_msg_vbrel_2",
					"maxclass": "message",
					"text": "32",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						880.0,
						656.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Tryb gry (polifonia / legato)",
					"annotation": "Wybiera sposób alokacji nut: Polifonia 2 (dwa głosy, trzecia nuta przejmuje najstarszy), Legato (jeden głos, nakładane nuty zmieniają wysokość bez ponownego ataku) lub Mono (jeden głos z ponownym atakiem).",
					"id": "obj-290",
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
						590.0,
						760.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						24.0,
						64.0,
						200.0,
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Tryb gry",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 2,
							"parameter_order": 57,
							"parameter_shortname": "Tryb gry",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Polifonia 2",
								"Legato",
								"Mono"
							]
						}
					},
					"varname": "playmode"
				}
			},
			{
				"box": {
					"id": "prepend_playmode",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						700.0,
						520.0,
						110.0,
						22.0
					],
					"text": "prepend playmode"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień I",
					"annotation": "Dostraja stopień I skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-293",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						784.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						106.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień I",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 58,
							"parameter_shortname": "T I",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp1"
				}
			},
			{
				"box": {
					"id": "obj-295",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						784.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend tp1"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień II",
					"annotation": "Dostraja stopień II skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-297",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						842.0,
						486.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						152.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień II",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 59,
							"parameter_shortname": "T II",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp2"
				}
			},
			{
				"box": {
					"id": "obj-299",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						842.0,
						790.0,
						100.0,
						22.0
					],
					"text": "prepend tp2"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień III",
					"annotation": "Dostraja stopień III skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-301",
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
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						198.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień III",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 60,
							"parameter_shortname": "T III",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp3"
				}
			},
			{
				"box": {
					"id": "obj-303",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						30.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp3"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień IV",
					"annotation": "Dostraja stopień IV skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-305",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						88.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						244.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień IV",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 61,
							"parameter_shortname": "T IV",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp4"
				}
			},
			{
				"box": {
					"id": "obj-307",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						88.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp4"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień V",
					"annotation": "Dostraja stopień V skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-309",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						146.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						290.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień V",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 62,
							"parameter_shortname": "T V",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp5"
				}
			},
			{
				"box": {
					"id": "obj-311",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						146.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp5"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień VI",
					"annotation": "Dostraja stopień VI skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-313",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						204.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						336.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień VI",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 63,
							"parameter_shortname": "T VI",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp6"
				}
			},
			{
				"box": {
					"id": "obj-315",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						204.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp6"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień VII",
					"annotation": "Dostraja stopień VII skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-317",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						262.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						382.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień VII",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 64,
							"parameter_shortname": "T VII",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp7"
				}
			},
			{
				"box": {
					"id": "obj-319",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						262.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp7"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień VIII",
					"annotation": "Dostraja stopień VIII skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-321",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						320.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						428.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień VIII",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 65,
							"parameter_shortname": "T VIII",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp8"
				}
			},
			{
				"box": {
					"id": "obj-323",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						320.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp8"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień IX",
					"annotation": "Dostraja stopień IX skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-325",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						378.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						474.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień IX",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 66,
							"parameter_shortname": "T IX",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp9"
				}
			},
			{
				"box": {
					"id": "obj-327",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						378.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp9"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień X",
					"annotation": "Dostraja stopień X skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-329",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						436.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						520.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień X",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 67,
							"parameter_shortname": "T X",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp10"
				}
			},
			{
				"box": {
					"id": "obj-331",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						436.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp10"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Temperament, stopień XI",
					"annotation": "Dostraja stopień XI skali powyżej rootu w centach względem stroju równomiernego. Wartości powtarzają się co oktawę; zero oznacza strój równomierny.",
					"id": "obj-333",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						494.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						566.0,
						70.0,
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
							"parameter_longname": "Temperament Stopień XI",
							"parameter_modmode": 0,
							"parameter_mmin": -50,
							"parameter_mmax": 50,
							"parameter_order": 68,
							"parameter_shortname": "T XI",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "tp11"
				}
			},
			{
				"box": {
					"id": "obj-335",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						494.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend tp11"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Temperament — root",
					"annotation": "Wybiera nutę odniesienia (root) skali. Stopnie I–XI liczone są od rootu; zmiana rootu transponuje cały temperament do innej tonacji.",
					"id": "obj-337",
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
						750.0,
						800.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						512.0,
						14.0,
						180.0,
						22.0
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Temperament Root",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 11,
							"parameter_order": 69,
							"parameter_shortname": "Root",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"C",
								"C#",
								"D",
								"D#",
								"E",
								"F",
								"F#",
								"G",
								"G#",
								"A",
								"A#",
								"B"
							]
						}
					},
					"varname": "tproot"
				}
			},
			{
				"box": {
					"id": "obj-339",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						552.0,
						880.0,
						100.0,
						22.0
					],
					"text": "prepend tproot"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Preset stroju",
					"annotation": "Wczytuje gotowy strój: równomierny, pitagorejski, średniotonowy 1/4, just intonation, Werckmeister III, Kirnberger III lub Maqam Rast. Preset ustawia root = C i 11 odchyłek.",
					"id": "obj-341",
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
						30.0,
						840.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						720.0,
						46.0,
						320.0,
						22.0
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Temperament Preset",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 6,
							"parameter_order": 70,
							"parameter_shortname": "Preset stroju",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Równomierny (12-TET)",
								"Pitagorejski",
								"Średniotonowy 1/4",
								"Just intonation (C)",
								"Werckmeister III",
								"Kirnberger III",
								"Maqam Rast (ćwierćtony)"
							]
						}
					},
					"varname": "tpreset"
				}
			},
			{
				"box": {
					"id": "tpreset_select",
					"maxclass": "newobj",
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
					"patching_rect": [
						560.0,
						500.0,
						130.0,
						22.0
					],
					"text": "select 0 1 2 3 4 5 6"
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						530.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_0",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						530.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_1",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						554.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_1",
					"maxclass": "message",
					"text": "13.685",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_1",
					"maxclass": "message",
					"text": "3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_1",
					"maxclass": "message",
					"text": "-5.865",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_1",
					"maxclass": "message",
					"text": "7.82",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_1",
					"maxclass": "message",
					"text": "-1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_1",
					"maxclass": "message",
					"text": "11.73",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_1",
					"maxclass": "message",
					"text": "1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_1",
					"maxclass": "message",
					"text": "15.64",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_1",
					"maxclass": "message",
					"text": "5.865",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_1",
					"maxclass": "message",
					"text": "-3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_1",
					"maxclass": "message",
					"text": "9.775",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						554.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_2",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						578.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_2",
					"maxclass": "message",
					"text": "-23.951",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_2",
					"maxclass": "message",
					"text": "-6.843",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_2",
					"maxclass": "message",
					"text": "10.265",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_2",
					"maxclass": "message",
					"text": "-13.686",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_2",
					"maxclass": "message",
					"text": "3.422",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_2",
					"maxclass": "message",
					"text": "-20.53",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_2",
					"maxclass": "message",
					"text": "-3.422",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_2",
					"maxclass": "message",
					"text": "-27.373",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_2",
					"maxclass": "message",
					"text": "-10.265",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_2",
					"maxclass": "message",
					"text": "6.843",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_2",
					"maxclass": "message",
					"text": "-17.108",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						578.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_3",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						602.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_3",
					"maxclass": "message",
					"text": "11.731",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_3",
					"maxclass": "message",
					"text": "3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_3",
					"maxclass": "message",
					"text": "15.641",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_3",
					"maxclass": "message",
					"text": "-13.686",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_3",
					"maxclass": "message",
					"text": "-1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_3",
					"maxclass": "message",
					"text": "-9.776",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_3",
					"maxclass": "message",
					"text": "1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_3",
					"maxclass": "message",
					"text": "13.686",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_3",
					"maxclass": "message",
					"text": "-15.641",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_3",
					"maxclass": "message",
					"text": "17.596",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_3",
					"maxclass": "message",
					"text": "-11.731",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						602.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_4",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						626.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_4",
					"maxclass": "message",
					"text": "-9.775",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_4",
					"maxclass": "message",
					"text": "-7.82",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_4",
					"maxclass": "message",
					"text": "-5.865",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_4",
					"maxclass": "message",
					"text": "-9.775",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_4",
					"maxclass": "message",
					"text": "-1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_4",
					"maxclass": "message",
					"text": "-11.73",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_4",
					"maxclass": "message",
					"text": "-3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_4",
					"maxclass": "message",
					"text": "-7.82",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_4",
					"maxclass": "message",
					"text": "-11.73",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_4",
					"maxclass": "message",
					"text": "-3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_4",
					"maxclass": "message",
					"text": "-7.82",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						626.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_5",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						650.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_5",
					"maxclass": "message",
					"text": "-9.775",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_5",
					"maxclass": "message",
					"text": "-6.843",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_5",
					"maxclass": "message",
					"text": "-5.865",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_5",
					"maxclass": "message",
					"text": "-13.686",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_5",
					"maxclass": "message",
					"text": "-1.955",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_5",
					"maxclass": "message",
					"text": "-9.776",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_5",
					"maxclass": "message",
					"text": "-3.422",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_5",
					"maxclass": "message",
					"text": "-7.82",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_5",
					"maxclass": "message",
					"text": "-10.265",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_5",
					"maxclass": "message",
					"text": "-3.91",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_5",
					"maxclass": "message",
					"text": "-11.731",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						650.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_root_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						560.0,
						674.0,
						50.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp1_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						620.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp2_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						666.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp3_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						712.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp4_6",
					"maxclass": "message",
					"text": "-50",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						758.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp5_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						804.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp6_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						850.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp7_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						896.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp8_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						942.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp9_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						988.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp10_6",
					"maxclass": "message",
					"text": "0",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1034.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "tpreset_msg_tp11_6",
					"maxclass": "message",
					"text": "-50",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1080.0,
						674.0,
						44.0,
						22.0
					]
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Modulacja Sustain (S Mod)",
					"annotation": "Ustawia, jak mocno wybrane źródło podnosi poziom Sustain obwiedni. Przy zerze modulacja jest wyłączona, a przy stu procentach pełne wychylenie źródła podnosi Sustain do 100%.",
					"id": "obj-428",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						668.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						50.0,
						62.0,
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
							"parameter_longname": "Sustain Mod",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 71,
							"parameter_shortname": "S Mod",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "smod"
				}
			},
			{
				"box": {
					"id": "obj-430",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						668.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend smod"
				}
			},
			{
				"box": {
					"appearance": 0,
					"showname": 0,
					"shownumber": 0,
					"annotation_name": "Modulacja Release (R Mod)",
					"annotation": "Ustawia, jak mocno wybrane źródło wydłuża czas Release obwiedni. Przy zerze modulacja jest wyłączona, a przy stu procentach pełne wychylenie źródła wydłuża Release do ośmiu razy.",
					"id": "obj-432",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						"float"
					],
					"parameter_enable": 1,
					"patching_rect": [
						726.0,
						548.0,
						44.0,
						44.0
					],
					"presentation": 1,
					"presentation_rect": [
						158.0,
						62.0,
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
							"parameter_longname": "Release Mod",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 100,
							"parameter_order": 72,
							"parameter_shortname": "R Mod",
							"parameter_type": 0,
							"parameter_unitstyle": 0
						}
					},
					"activedialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"activefgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"activeneedlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"dialcolor": [
						0.298039,
						0.298039,
						0.298039,
						1.0
					],
					"fgdialcolor": [
						0.011765,
						0.764706,
						0.835294,
						1.0
					],
					"needlecolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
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
					"varname": "rmod"
				}
			},
			{
				"box": {
					"id": "obj-434",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						726.0,
						820.0,
						100.0,
						22.0
					],
					"text": "prepend rmod"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Źródło modulacji Sustain",
					"annotation": "Wybiera kontroler MIDI dla modulacji Sustain: Osmose Press (MPE) lub Slide (CC74), Velocity, Mod Wheel (CC1), Breath (CC2), Foot pedal (CC4), Expression (CC11) albo oś Touché (CC16–CC19). Mod Wheel (CC1) jednocześnie przełącza Bank, jak w oryginale.",
					"id": "obj-436",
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
						270.0,
						840.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						248.0,
						50.0,
						320.0,
						22.0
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Sustain Mod Źródło",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 11,
							"parameter_order": 73,
							"parameter_shortname": "Źr. S Mod",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Wyłączony",
								"Osmose Press (MPE)",
								"Osmose Slide (CC74)",
								"Velocity",
								"Mod Wheel (CC1)",
								"Breath (CC2)",
								"Foot pedal (CC4)",
								"Expression (CC11)",
								"Touché dół (CC16)",
								"Touché góra (CC17)",
								"Touché lewo (CC18)",
								"Touché prawo (CC19)"
							]
						}
					},
					"varname": "smodsrc"
				}
			},
			{
				"box": {
					"id": "obj-438",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						784.0,
						880.0,
						100.0,
						22.0
					],
					"text": "prepend smodsrc"
				}
			},
			{
				"box": {
					"appearance": 0,
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
					"annotation_name": "Źródło modulacji Release",
					"annotation": "Wybiera kontroler MIDI dla modulacji Release: Osmose Press (MPE) lub Slide (CC74), Velocity, Mod Wheel (CC1), Breath (CC2), Foot pedal (CC4), Expression (CC11) albo oś Touché (CC16–CC19). Mod Wheel (CC1) jednocześnie przełącza Bank, jak w oryginale.",
					"id": "obj-440",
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
						350.0,
						840.0,
						60.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						248.0,
						96.0,
						320.0,
						22.0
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
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Release Mod Źródło",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 11,
							"parameter_order": 74,
							"parameter_shortname": "Źr. R Mod",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Wyłączony",
								"Osmose Press (MPE)",
								"Osmose Slide (CC74)",
								"Velocity",
								"Mod Wheel (CC1)",
								"Breath (CC2)",
								"Foot pedal (CC4)",
								"Expression (CC11)",
								"Touché dół (CC16)",
								"Touché góra (CC17)",
								"Touché lewo (CC18)",
								"Touché prawo (CC19)"
							]
						}
					},
					"varname": "rmodsrc"
				}
			},
			{
				"box": {
					"id": "obj-442",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						842.0,
						880.0,
						100.0,
						22.0
					],
					"text": "prepend rmodsrc"
				}
			},
			{
				"box": {
					"annotation_name": "Strona urządzenia",
					"annotation": "Przełącza widok urządzenia między stroną Miks (kanały, miks, wibrato, efekty), Filtry (częstotliwość, dobroć, Follow/Formant), Gra (tryb gry), Strój (temperament) i S/R (modulacje Sustain i Release z Osmose, Touché lub CC).",
					"id": "obj-444",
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
						1180.0,
						560.0,
						144.0,
						24.0
					],
					"presentation": 1,
					"presentation_rect": [
						1094.0,
						38.0,
						152.0,
						24.0
					],
					"fontname": "Ableton Sans Small",
					"fontsize": 10.0,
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
						0.267,
						0.267,
						0.267,
						1.0
					],
					"activebgoncolor": [
						0.267,
						0.267,
						0.267,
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
					"textoncolor": [
						0.847059,
						0.847059,
						0.847059,
						1.0
					],
					"rounded": 2.0,
					"mode": 0,
					"multiline": 0,
					"num_lines_patching": 1,
					"num_lines_presentation": 1,
					"spacing_x": 2.0,
					"spacing_y": 2.0,
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_initial": [
								0
							],
							"parameter_initial_enable": 1,
							"parameter_longname": "Strona",
							"parameter_modmode": 0,
							"parameter_mmin": 0,
							"parameter_mmax": 4,
							"parameter_order": 75,
							"parameter_shortname": "Strona",
							"parameter_type": 2,
							"parameter_unitstyle": 0,
							"parameter_enum": [
								"Miks",
								"Filtry",
								"Gra",
								"Strój",
								"S/R"
							]
						}
					},
					"varname": "page"
				}
			},
			{
				"box": {
					"id": "prepend_page",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1180.0,
						620.0,
						80.0,
						22.0
					],
					"text": "prepend page"
				}
			},
			{
				"box": {
					"id": "page_select",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 5,
					"outlettype": [
						"",
						"",
						"",
						"",
						""
					],
					"patching_rect": [
						1180.0,
						650.0,
						80.0,
						22.0
					],
					"text": "select 0 1 2 3 4"
				}
			},
			{
				"box": {
					"id": "page_msg_0_d1a",
					"maxclass": "message",
					"text": "script show d1a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d1b",
					"maxclass": "message",
					"text": "script show d1b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d1c",
					"maxclass": "message",
					"text": "script show d1c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_mix1",
					"maxclass": "message",
					"text": "script show mix1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_pan1",
					"maxclass": "message",
					"text": "script show pan1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_q1",
					"maxclass": "message",
					"text": "script hide q1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_cf1",
					"maxclass": "message",
					"text": "script hide cf1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_fol1",
					"maxclass": "message",
					"text": "script hide fol1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d2a",
					"maxclass": "message",
					"text": "script show d2a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d2b",
					"maxclass": "message",
					"text": "script show d2b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d2c",
					"maxclass": "message",
					"text": "script show d2c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_mix2",
					"maxclass": "message",
					"text": "script show mix2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_pan2",
					"maxclass": "message",
					"text": "script show pan2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_q2",
					"maxclass": "message",
					"text": "script hide q2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_cf2",
					"maxclass": "message",
					"text": "script hide cf2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_fol2",
					"maxclass": "message",
					"text": "script hide fol2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d3a",
					"maxclass": "message",
					"text": "script show d3a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d3b",
					"maxclass": "message",
					"text": "script show d3b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d3c",
					"maxclass": "message",
					"text": "script show d3c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_mix3",
					"maxclass": "message",
					"text": "script show mix3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_pan3",
					"maxclass": "message",
					"text": "script show pan3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_q3",
					"maxclass": "message",
					"text": "script hide q3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_cf3",
					"maxclass": "message",
					"text": "script hide cf3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_fol3",
					"maxclass": "message",
					"text": "script hide fol3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d4a",
					"maxclass": "message",
					"text": "script show d4a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d4b",
					"maxclass": "message",
					"text": "script show d4b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_d4c",
					"maxclass": "message",
					"text": "script show d4c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_mix4",
					"maxclass": "message",
					"text": "script show mix4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_pan4",
					"maxclass": "message",
					"text": "script show pan4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_q4",
					"maxclass": "message",
					"text": "script hide q4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_cf4",
					"maxclass": "message",
					"text": "script hide cf4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_fol4",
					"maxclass": "message",
					"text": "script hide fol4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_nba",
					"maxclass": "message",
					"text": "script show nba",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_nbb",
					"maxclass": "message",
					"text": "script show nbb",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_nbc",
					"maxclass": "message",
					"text": "script show nbc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_auxdet",
					"maxclass": "message",
					"text": "script show auxdet",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_auxmix",
					"maxclass": "message",
					"text": "script show auxmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_transpose",
					"maxclass": "message",
					"text": "script show transpose",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tune",
					"maxclass": "message",
					"text": "script show tune",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_portamento",
					"maxclass": "message",
					"text": "script show portamento",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_vibrato",
					"maxclass": "message",
					"text": "script show vibrato",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_vbrate",
					"maxclass": "message",
					"text": "script show vbrate",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_vbatk",
					"maxclass": "message",
					"text": "script show vbatk",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_vbrel",
					"maxclass": "message",
					"text": "script show vbrel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_bendr",
					"maxclass": "message",
					"text": "script show bendr",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_attack",
					"maxclass": "message",
					"text": "script show attack",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_decay",
					"maxclass": "message",
					"text": "script show decay",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_sustain",
					"maxclass": "message",
					"text": "script show sustain",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_release",
					"maxclass": "message",
					"text": "script show release",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_velsens",
					"maxclass": "message",
					"text": "script show velsens",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_revmix",
					"maxclass": "message",
					"text": "script show revmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_revsize",
					"maxclass": "message",
					"text": "script show revsize",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_pshift",
					"maxclass": "message",
					"text": "script show pshift",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_psmix",
					"maxclass": "message",
					"text": "script show psmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_level",
					"maxclass": "message",
					"text": "script show level",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_bank",
					"maxclass": "message",
					"text": "script show bank",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_vibsel",
					"maxclass": "message",
					"text": "script show vibsel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_playmode",
					"maxclass": "message",
					"text": "script hide playmode",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp1",
					"maxclass": "message",
					"text": "script hide tp1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp2",
					"maxclass": "message",
					"text": "script hide tp2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp3",
					"maxclass": "message",
					"text": "script hide tp3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp4",
					"maxclass": "message",
					"text": "script hide tp4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp5",
					"maxclass": "message",
					"text": "script hide tp5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp6",
					"maxclass": "message",
					"text": "script hide tp6",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp7",
					"maxclass": "message",
					"text": "script hide tp7",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp8",
					"maxclass": "message",
					"text": "script hide tp8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp9",
					"maxclass": "message",
					"text": "script hide tp9",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp10",
					"maxclass": "message",
					"text": "script hide tp10",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tp11",
					"maxclass": "message",
					"text": "script hide tp11",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tproot",
					"maxclass": "message",
					"text": "script hide tproot",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_tpreset",
					"maxclass": "message",
					"text": "script hide tpreset",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_smod",
					"maxclass": "message",
					"text": "script hide smod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_rmod",
					"maxclass": "message",
					"text": "script hide rmod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_smodsrc",
					"maxclass": "message",
					"text": "script hide smodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_0_rmodsrc",
					"maxclass": "message",
					"text": "script hide rmodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						820.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d1a",
					"maxclass": "message",
					"text": "script hide d1a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d1b",
					"maxclass": "message",
					"text": "script hide d1b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d1c",
					"maxclass": "message",
					"text": "script hide d1c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_mix1",
					"maxclass": "message",
					"text": "script hide mix1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_pan1",
					"maxclass": "message",
					"text": "script hide pan1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_q1",
					"maxclass": "message",
					"text": "script show q1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_cf1",
					"maxclass": "message",
					"text": "script show cf1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_fol1",
					"maxclass": "message",
					"text": "script show fol1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d2a",
					"maxclass": "message",
					"text": "script hide d2a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d2b",
					"maxclass": "message",
					"text": "script hide d2b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d2c",
					"maxclass": "message",
					"text": "script hide d2c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_mix2",
					"maxclass": "message",
					"text": "script hide mix2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_pan2",
					"maxclass": "message",
					"text": "script hide pan2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_q2",
					"maxclass": "message",
					"text": "script show q2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_cf2",
					"maxclass": "message",
					"text": "script show cf2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_fol2",
					"maxclass": "message",
					"text": "script show fol2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d3a",
					"maxclass": "message",
					"text": "script hide d3a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d3b",
					"maxclass": "message",
					"text": "script hide d3b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d3c",
					"maxclass": "message",
					"text": "script hide d3c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_mix3",
					"maxclass": "message",
					"text": "script hide mix3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_pan3",
					"maxclass": "message",
					"text": "script hide pan3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_q3",
					"maxclass": "message",
					"text": "script show q3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_cf3",
					"maxclass": "message",
					"text": "script show cf3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_fol3",
					"maxclass": "message",
					"text": "script show fol3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d4a",
					"maxclass": "message",
					"text": "script hide d4a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d4b",
					"maxclass": "message",
					"text": "script hide d4b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_d4c",
					"maxclass": "message",
					"text": "script hide d4c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_mix4",
					"maxclass": "message",
					"text": "script hide mix4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_pan4",
					"maxclass": "message",
					"text": "script hide pan4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_q4",
					"maxclass": "message",
					"text": "script show q4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_cf4",
					"maxclass": "message",
					"text": "script show cf4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_fol4",
					"maxclass": "message",
					"text": "script show fol4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_nba",
					"maxclass": "message",
					"text": "script hide nba",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_nbb",
					"maxclass": "message",
					"text": "script hide nbb",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_nbc",
					"maxclass": "message",
					"text": "script hide nbc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_auxdet",
					"maxclass": "message",
					"text": "script hide auxdet",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_auxmix",
					"maxclass": "message",
					"text": "script hide auxmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_transpose",
					"maxclass": "message",
					"text": "script hide transpose",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tune",
					"maxclass": "message",
					"text": "script hide tune",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_portamento",
					"maxclass": "message",
					"text": "script hide portamento",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_vibrato",
					"maxclass": "message",
					"text": "script hide vibrato",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_vbrate",
					"maxclass": "message",
					"text": "script hide vbrate",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_vbatk",
					"maxclass": "message",
					"text": "script hide vbatk",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_vbrel",
					"maxclass": "message",
					"text": "script hide vbrel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_bendr",
					"maxclass": "message",
					"text": "script hide bendr",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_attack",
					"maxclass": "message",
					"text": "script hide attack",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_decay",
					"maxclass": "message",
					"text": "script hide decay",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_sustain",
					"maxclass": "message",
					"text": "script hide sustain",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_release",
					"maxclass": "message",
					"text": "script hide release",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_velsens",
					"maxclass": "message",
					"text": "script hide velsens",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_revmix",
					"maxclass": "message",
					"text": "script hide revmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_revsize",
					"maxclass": "message",
					"text": "script hide revsize",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_pshift",
					"maxclass": "message",
					"text": "script hide pshift",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_psmix",
					"maxclass": "message",
					"text": "script hide psmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_level",
					"maxclass": "message",
					"text": "script hide level",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_bank",
					"maxclass": "message",
					"text": "script hide bank",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_vibsel",
					"maxclass": "message",
					"text": "script hide vibsel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_playmode",
					"maxclass": "message",
					"text": "script hide playmode",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp1",
					"maxclass": "message",
					"text": "script hide tp1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp2",
					"maxclass": "message",
					"text": "script hide tp2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp3",
					"maxclass": "message",
					"text": "script hide tp3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp4",
					"maxclass": "message",
					"text": "script hide tp4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp5",
					"maxclass": "message",
					"text": "script hide tp5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp6",
					"maxclass": "message",
					"text": "script hide tp6",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp7",
					"maxclass": "message",
					"text": "script hide tp7",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp8",
					"maxclass": "message",
					"text": "script hide tp8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp9",
					"maxclass": "message",
					"text": "script hide tp9",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp10",
					"maxclass": "message",
					"text": "script hide tp10",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tp11",
					"maxclass": "message",
					"text": "script hide tp11",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tproot",
					"maxclass": "message",
					"text": "script hide tproot",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_tpreset",
					"maxclass": "message",
					"text": "script hide tpreset",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_smod",
					"maxclass": "message",
					"text": "script hide smod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_rmod",
					"maxclass": "message",
					"text": "script hide rmod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_smodsrc",
					"maxclass": "message",
					"text": "script hide smodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_1_rmodsrc",
					"maxclass": "message",
					"text": "script hide rmodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						960.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d1a",
					"maxclass": "message",
					"text": "script hide d1a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d1b",
					"maxclass": "message",
					"text": "script hide d1b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d1c",
					"maxclass": "message",
					"text": "script hide d1c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_mix1",
					"maxclass": "message",
					"text": "script hide mix1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_pan1",
					"maxclass": "message",
					"text": "script hide pan1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_q1",
					"maxclass": "message",
					"text": "script hide q1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_cf1",
					"maxclass": "message",
					"text": "script hide cf1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_fol1",
					"maxclass": "message",
					"text": "script hide fol1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d2a",
					"maxclass": "message",
					"text": "script hide d2a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d2b",
					"maxclass": "message",
					"text": "script hide d2b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d2c",
					"maxclass": "message",
					"text": "script hide d2c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_mix2",
					"maxclass": "message",
					"text": "script hide mix2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_pan2",
					"maxclass": "message",
					"text": "script hide pan2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_q2",
					"maxclass": "message",
					"text": "script hide q2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_cf2",
					"maxclass": "message",
					"text": "script hide cf2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_fol2",
					"maxclass": "message",
					"text": "script hide fol2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d3a",
					"maxclass": "message",
					"text": "script hide d3a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d3b",
					"maxclass": "message",
					"text": "script hide d3b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d3c",
					"maxclass": "message",
					"text": "script hide d3c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_mix3",
					"maxclass": "message",
					"text": "script hide mix3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_pan3",
					"maxclass": "message",
					"text": "script hide pan3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_q3",
					"maxclass": "message",
					"text": "script hide q3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_cf3",
					"maxclass": "message",
					"text": "script hide cf3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_fol3",
					"maxclass": "message",
					"text": "script hide fol3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d4a",
					"maxclass": "message",
					"text": "script hide d4a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d4b",
					"maxclass": "message",
					"text": "script hide d4b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_d4c",
					"maxclass": "message",
					"text": "script hide d4c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_mix4",
					"maxclass": "message",
					"text": "script hide mix4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_pan4",
					"maxclass": "message",
					"text": "script hide pan4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_q4",
					"maxclass": "message",
					"text": "script hide q4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_cf4",
					"maxclass": "message",
					"text": "script hide cf4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_fol4",
					"maxclass": "message",
					"text": "script hide fol4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_nba",
					"maxclass": "message",
					"text": "script hide nba",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_nbb",
					"maxclass": "message",
					"text": "script hide nbb",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_nbc",
					"maxclass": "message",
					"text": "script hide nbc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_auxdet",
					"maxclass": "message",
					"text": "script hide auxdet",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_auxmix",
					"maxclass": "message",
					"text": "script hide auxmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_transpose",
					"maxclass": "message",
					"text": "script hide transpose",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tune",
					"maxclass": "message",
					"text": "script hide tune",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_portamento",
					"maxclass": "message",
					"text": "script hide portamento",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_vibrato",
					"maxclass": "message",
					"text": "script hide vibrato",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_vbrate",
					"maxclass": "message",
					"text": "script hide vbrate",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_vbatk",
					"maxclass": "message",
					"text": "script hide vbatk",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_vbrel",
					"maxclass": "message",
					"text": "script hide vbrel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_bendr",
					"maxclass": "message",
					"text": "script hide bendr",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_attack",
					"maxclass": "message",
					"text": "script hide attack",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_decay",
					"maxclass": "message",
					"text": "script hide decay",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_sustain",
					"maxclass": "message",
					"text": "script hide sustain",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_release",
					"maxclass": "message",
					"text": "script hide release",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_velsens",
					"maxclass": "message",
					"text": "script hide velsens",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_revmix",
					"maxclass": "message",
					"text": "script hide revmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_revsize",
					"maxclass": "message",
					"text": "script hide revsize",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_pshift",
					"maxclass": "message",
					"text": "script hide pshift",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_psmix",
					"maxclass": "message",
					"text": "script hide psmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_level",
					"maxclass": "message",
					"text": "script hide level",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_bank",
					"maxclass": "message",
					"text": "script hide bank",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_vibsel",
					"maxclass": "message",
					"text": "script hide vibsel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_playmode",
					"maxclass": "message",
					"text": "script show playmode",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp1",
					"maxclass": "message",
					"text": "script hide tp1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp2",
					"maxclass": "message",
					"text": "script hide tp2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp3",
					"maxclass": "message",
					"text": "script hide tp3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp4",
					"maxclass": "message",
					"text": "script hide tp4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp5",
					"maxclass": "message",
					"text": "script hide tp5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp6",
					"maxclass": "message",
					"text": "script hide tp6",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp7",
					"maxclass": "message",
					"text": "script hide tp7",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp8",
					"maxclass": "message",
					"text": "script hide tp8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp9",
					"maxclass": "message",
					"text": "script hide tp9",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp10",
					"maxclass": "message",
					"text": "script hide tp10",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tp11",
					"maxclass": "message",
					"text": "script hide tp11",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tproot",
					"maxclass": "message",
					"text": "script hide tproot",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_tpreset",
					"maxclass": "message",
					"text": "script hide tpreset",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_smod",
					"maxclass": "message",
					"text": "script hide smod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_rmod",
					"maxclass": "message",
					"text": "script hide rmod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_smodsrc",
					"maxclass": "message",
					"text": "script hide smodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_2_rmodsrc",
					"maxclass": "message",
					"text": "script hide rmodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1100.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d1a",
					"maxclass": "message",
					"text": "script hide d1a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d1b",
					"maxclass": "message",
					"text": "script hide d1b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d1c",
					"maxclass": "message",
					"text": "script hide d1c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_mix1",
					"maxclass": "message",
					"text": "script hide mix1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_pan1",
					"maxclass": "message",
					"text": "script hide pan1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_q1",
					"maxclass": "message",
					"text": "script hide q1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_cf1",
					"maxclass": "message",
					"text": "script hide cf1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_fol1",
					"maxclass": "message",
					"text": "script hide fol1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d2a",
					"maxclass": "message",
					"text": "script hide d2a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d2b",
					"maxclass": "message",
					"text": "script hide d2b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d2c",
					"maxclass": "message",
					"text": "script hide d2c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_mix2",
					"maxclass": "message",
					"text": "script hide mix2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_pan2",
					"maxclass": "message",
					"text": "script hide pan2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_q2",
					"maxclass": "message",
					"text": "script hide q2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_cf2",
					"maxclass": "message",
					"text": "script hide cf2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_fol2",
					"maxclass": "message",
					"text": "script hide fol2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d3a",
					"maxclass": "message",
					"text": "script hide d3a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d3b",
					"maxclass": "message",
					"text": "script hide d3b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d3c",
					"maxclass": "message",
					"text": "script hide d3c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_mix3",
					"maxclass": "message",
					"text": "script hide mix3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_pan3",
					"maxclass": "message",
					"text": "script hide pan3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_q3",
					"maxclass": "message",
					"text": "script hide q3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_cf3",
					"maxclass": "message",
					"text": "script hide cf3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_fol3",
					"maxclass": "message",
					"text": "script hide fol3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d4a",
					"maxclass": "message",
					"text": "script hide d4a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d4b",
					"maxclass": "message",
					"text": "script hide d4b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_d4c",
					"maxclass": "message",
					"text": "script hide d4c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_mix4",
					"maxclass": "message",
					"text": "script hide mix4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_pan4",
					"maxclass": "message",
					"text": "script hide pan4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_q4",
					"maxclass": "message",
					"text": "script hide q4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_cf4",
					"maxclass": "message",
					"text": "script hide cf4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_fol4",
					"maxclass": "message",
					"text": "script hide fol4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_nba",
					"maxclass": "message",
					"text": "script hide nba",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_nbb",
					"maxclass": "message",
					"text": "script hide nbb",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_nbc",
					"maxclass": "message",
					"text": "script hide nbc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_auxdet",
					"maxclass": "message",
					"text": "script hide auxdet",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_auxmix",
					"maxclass": "message",
					"text": "script hide auxmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_transpose",
					"maxclass": "message",
					"text": "script hide transpose",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tune",
					"maxclass": "message",
					"text": "script hide tune",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_portamento",
					"maxclass": "message",
					"text": "script hide portamento",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_vibrato",
					"maxclass": "message",
					"text": "script hide vibrato",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_vbrate",
					"maxclass": "message",
					"text": "script hide vbrate",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_vbatk",
					"maxclass": "message",
					"text": "script hide vbatk",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_vbrel",
					"maxclass": "message",
					"text": "script hide vbrel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_bendr",
					"maxclass": "message",
					"text": "script hide bendr",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_attack",
					"maxclass": "message",
					"text": "script hide attack",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_decay",
					"maxclass": "message",
					"text": "script hide decay",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_sustain",
					"maxclass": "message",
					"text": "script hide sustain",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_release",
					"maxclass": "message",
					"text": "script hide release",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_velsens",
					"maxclass": "message",
					"text": "script hide velsens",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_revmix",
					"maxclass": "message",
					"text": "script hide revmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_revsize",
					"maxclass": "message",
					"text": "script hide revsize",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_pshift",
					"maxclass": "message",
					"text": "script hide pshift",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_psmix",
					"maxclass": "message",
					"text": "script hide psmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_level",
					"maxclass": "message",
					"text": "script hide level",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_bank",
					"maxclass": "message",
					"text": "script hide bank",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_vibsel",
					"maxclass": "message",
					"text": "script hide vibsel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_playmode",
					"maxclass": "message",
					"text": "script hide playmode",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp1",
					"maxclass": "message",
					"text": "script show tp1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp2",
					"maxclass": "message",
					"text": "script show tp2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp3",
					"maxclass": "message",
					"text": "script show tp3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp4",
					"maxclass": "message",
					"text": "script show tp4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp5",
					"maxclass": "message",
					"text": "script show tp5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp6",
					"maxclass": "message",
					"text": "script show tp6",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp7",
					"maxclass": "message",
					"text": "script show tp7",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp8",
					"maxclass": "message",
					"text": "script show tp8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp9",
					"maxclass": "message",
					"text": "script show tp9",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp10",
					"maxclass": "message",
					"text": "script show tp10",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tp11",
					"maxclass": "message",
					"text": "script show tp11",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tproot",
					"maxclass": "message",
					"text": "script show tproot",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_tpreset",
					"maxclass": "message",
					"text": "script show tpreset",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_smod",
					"maxclass": "message",
					"text": "script hide smod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_rmod",
					"maxclass": "message",
					"text": "script hide rmod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_smodsrc",
					"maxclass": "message",
					"text": "script hide smodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_3_rmodsrc",
					"maxclass": "message",
					"text": "script hide rmodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1240.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d1a",
					"maxclass": "message",
					"text": "script hide d1a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d1b",
					"maxclass": "message",
					"text": "script hide d1b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d1c",
					"maxclass": "message",
					"text": "script hide d1c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_mix1",
					"maxclass": "message",
					"text": "script hide mix1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_pan1",
					"maxclass": "message",
					"text": "script hide pan1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_q1",
					"maxclass": "message",
					"text": "script hide q1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_cf1",
					"maxclass": "message",
					"text": "script hide cf1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_fol1",
					"maxclass": "message",
					"text": "script hide fol1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d2a",
					"maxclass": "message",
					"text": "script hide d2a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d2b",
					"maxclass": "message",
					"text": "script hide d2b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d2c",
					"maxclass": "message",
					"text": "script hide d2c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_mix2",
					"maxclass": "message",
					"text": "script hide mix2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_pan2",
					"maxclass": "message",
					"text": "script hide pan2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_q2",
					"maxclass": "message",
					"text": "script hide q2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_cf2",
					"maxclass": "message",
					"text": "script hide cf2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_fol2",
					"maxclass": "message",
					"text": "script hide fol2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d3a",
					"maxclass": "message",
					"text": "script hide d3a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d3b",
					"maxclass": "message",
					"text": "script hide d3b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d3c",
					"maxclass": "message",
					"text": "script hide d3c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_mix3",
					"maxclass": "message",
					"text": "script hide mix3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_pan3",
					"maxclass": "message",
					"text": "script hide pan3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_q3",
					"maxclass": "message",
					"text": "script hide q3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_cf3",
					"maxclass": "message",
					"text": "script hide cf3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_fol3",
					"maxclass": "message",
					"text": "script hide fol3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d4a",
					"maxclass": "message",
					"text": "script hide d4a",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d4b",
					"maxclass": "message",
					"text": "script hide d4b",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_d4c",
					"maxclass": "message",
					"text": "script hide d4c",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_mix4",
					"maxclass": "message",
					"text": "script hide mix4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_pan4",
					"maxclass": "message",
					"text": "script hide pan4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_q4",
					"maxclass": "message",
					"text": "script hide q4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_cf4",
					"maxclass": "message",
					"text": "script hide cf4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_fol4",
					"maxclass": "message",
					"text": "script hide fol4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_nba",
					"maxclass": "message",
					"text": "script hide nba",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_nbb",
					"maxclass": "message",
					"text": "script hide nbb",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_nbc",
					"maxclass": "message",
					"text": "script hide nbc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_auxdet",
					"maxclass": "message",
					"text": "script hide auxdet",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_auxmix",
					"maxclass": "message",
					"text": "script hide auxmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_transpose",
					"maxclass": "message",
					"text": "script hide transpose",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tune",
					"maxclass": "message",
					"text": "script hide tune",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_portamento",
					"maxclass": "message",
					"text": "script hide portamento",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_vibrato",
					"maxclass": "message",
					"text": "script hide vibrato",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_vbrate",
					"maxclass": "message",
					"text": "script hide vbrate",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_vbatk",
					"maxclass": "message",
					"text": "script hide vbatk",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_vbrel",
					"maxclass": "message",
					"text": "script hide vbrel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_bendr",
					"maxclass": "message",
					"text": "script hide bendr",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_attack",
					"maxclass": "message",
					"text": "script hide attack",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						890.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_decay",
					"maxclass": "message",
					"text": "script hide decay",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						912.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_sustain",
					"maxclass": "message",
					"text": "script hide sustain",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						934.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_release",
					"maxclass": "message",
					"text": "script hide release",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						956.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_velsens",
					"maxclass": "message",
					"text": "script hide velsens",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						978.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_revmix",
					"maxclass": "message",
					"text": "script hide revmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1000.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_revsize",
					"maxclass": "message",
					"text": "script hide revsize",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1022.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_pshift",
					"maxclass": "message",
					"text": "script hide pshift",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1044.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_psmix",
					"maxclass": "message",
					"text": "script hide psmix",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1066.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_level",
					"maxclass": "message",
					"text": "script hide level",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1088.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_bank",
					"maxclass": "message",
					"text": "script hide bank",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1110.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_vibsel",
					"maxclass": "message",
					"text": "script hide vibsel",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1132.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_playmode",
					"maxclass": "message",
					"text": "script hide playmode",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1154.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp1",
					"maxclass": "message",
					"text": "script hide tp1",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1176.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp2",
					"maxclass": "message",
					"text": "script hide tp2",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						1198.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp3",
					"maxclass": "message",
					"text": "script hide tp3",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						560.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp4",
					"maxclass": "message",
					"text": "script hide tp4",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						582.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp5",
					"maxclass": "message",
					"text": "script hide tp5",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						604.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp6",
					"maxclass": "message",
					"text": "script hide tp6",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						626.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp7",
					"maxclass": "message",
					"text": "script hide tp7",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						648.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp8",
					"maxclass": "message",
					"text": "script hide tp8",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						670.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp9",
					"maxclass": "message",
					"text": "script hide tp9",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						692.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp10",
					"maxclass": "message",
					"text": "script hide tp10",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						714.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tp11",
					"maxclass": "message",
					"text": "script hide tp11",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						736.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tproot",
					"maxclass": "message",
					"text": "script hide tproot",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						758.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_tpreset",
					"maxclass": "message",
					"text": "script hide tpreset",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						780.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_smod",
					"maxclass": "message",
					"text": "script show smod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						802.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_rmod",
					"maxclass": "message",
					"text": "script show rmod",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						824.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_smodsrc",
					"maxclass": "message",
					"text": "script show smodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						846.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "page_msg_4_rmodsrc",
					"maxclass": "message",
					"text": "script show rmodsrc",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						""
					],
					"patching_rect": [
						1380.0,
						868.0,
						130.0,
						22.0
					]
				}
			},
			{
				"box": {
					"id": "ctl_route",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"outlettype": [
						"",
						""
					],
					"patching_rect": [
						470.0,
						80.0,
						60.0,
						22.0
					],
					"text": "route 1"
				}
			},
			{
				"box": {
					"id": "cc_expr",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"outlettype": [
						"int"
					],
					"patching_rect": [
						470.0,
						120.0,
						140.0,
						22.0
					],
					"text": "expr int($f1 / 42.6667)"
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"destination": [
						"plugout_obj",
						0
					],
					"source": [
						"gen_obj",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"plugout_obj",
						1
					],
					"source": [
						"gen_obj",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"midiparse_obj",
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
						"osmose_js",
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
						"prepend_mbend",
						0
					],
					"source": [
						"osmose_js",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mbend",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mpress",
						0
					],
					"source": [
						"osmose_js",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mpress",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mslide",
						0
					],
					"source": [
						"osmose_js",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mslide",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mafter",
						0
					],
					"source": [
						"osmose_js",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mafter",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc74",
						0
					],
					"source": [
						"osmose_js",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc74",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc1",
						0
					],
					"source": [
						"osmose_js",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc2",
						0
					],
					"source": [
						"osmose_js",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc4",
						0
					],
					"source": [
						"osmose_js",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc11",
						0
					],
					"source": [
						"osmose_js",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc16",
						0
					],
					"source": [
						"osmose_js",
						7
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc16",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc17",
						0
					],
					"source": [
						"osmose_js",
						8
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc17",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc18",
						0
					],
					"source": [
						"osmose_js",
						9
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc18",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_mcc19",
						0
					],
					"source": [
						"osmose_js",
						10
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"prepend_mcc19",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"poly_js",
						0
					],
					"source": [
						"midiparse_obj",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"poly_js",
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
						"poly_js",
						1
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
						"obj-27",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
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
						"obj-23",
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
						"obj-33",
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
						"obj-33",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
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
						"obj-29",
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
						"obj-39",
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
						"obj-39",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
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
						"obj-35",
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
						"obj-43",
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
						"gen_obj",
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
						"obj-1",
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
						"obj-41",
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
						"obj-47",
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
						"gen_obj",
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
						"obj-47",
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
						"thisdev_obj",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-51",
						0
					],
					"source": [
						"obj-49",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-51",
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
						"obj-51",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-49",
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
						"obj-55",
						0
					],
					"source": [
						"obj-53",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-55",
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
						"obj-55",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-53",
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
						"obj-59",
						0
					],
					"source": [
						"obj-57",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-59",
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
						"obj-59",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"toggle_ov_fol1",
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
						"obj-57",
						0
					],
					"source": [
						"toggle_ov_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-66",
						0
					],
					"source": [
						"obj-62",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-64",
						0
					],
					"source": [
						"obj-66",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-64",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-62",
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
						"obj-72",
						0
					],
					"source": [
						"obj-68",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-70",
						0
					],
					"source": [
						"obj-72",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-70",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-68",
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
						"obj-78",
						0
					],
					"source": [
						"obj-74",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-76",
						0
					],
					"source": [
						"obj-78",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-76",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-74",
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
						"obj-82",
						0
					],
					"source": [
						"obj-80",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-82",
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
						"obj-82",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-80",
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
						"obj-86",
						0
					],
					"source": [
						"obj-84",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-86",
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
						"obj-86",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-84",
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
						"obj-90",
						0
					],
					"source": [
						"obj-88",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-90",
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
						"obj-90",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-88",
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
						"obj-94",
						0
					],
					"source": [
						"obj-92",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-94",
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
						"obj-94",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-92",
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
						"obj-98",
						0
					],
					"source": [
						"obj-96",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-98",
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
						"obj-98",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"toggle_ov_fol2",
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
						"obj-96",
						0
					],
					"source": [
						"toggle_ov_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-105",
						0
					],
					"source": [
						"obj-101",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-103",
						0
					],
					"source": [
						"obj-105",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-103",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-101",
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
						"obj-111",
						0
					],
					"source": [
						"obj-107",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-109",
						0
					],
					"source": [
						"obj-111",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-109",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-107",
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
						"obj-117",
						0
					],
					"source": [
						"obj-113",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-115",
						0
					],
					"source": [
						"obj-117",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-115",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-113",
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
						"obj-121",
						0
					],
					"source": [
						"obj-119",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-121",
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
						"obj-121",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-119",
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
						"obj-125",
						0
					],
					"source": [
						"obj-123",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-125",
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
						"obj-125",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-123",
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
						"obj-129",
						0
					],
					"source": [
						"obj-127",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-129",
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
						"obj-129",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-127",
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
						"obj-133",
						0
					],
					"source": [
						"obj-131",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-133",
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
						"obj-133",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-131",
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
						"obj-137",
						0
					],
					"source": [
						"obj-135",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-137",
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
						"obj-137",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"toggle_ov_fol3",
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
						"obj-135",
						0
					],
					"source": [
						"toggle_ov_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-144",
						0
					],
					"source": [
						"obj-140",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-142",
						0
					],
					"source": [
						"obj-144",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-142",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-140",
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
						"obj-150",
						0
					],
					"source": [
						"obj-146",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-148",
						0
					],
					"source": [
						"obj-150",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-148",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-146",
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
						"obj-156",
						0
					],
					"source": [
						"obj-152",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-154",
						0
					],
					"source": [
						"obj-156",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-154",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-152",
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
						"obj-160",
						0
					],
					"source": [
						"obj-158",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-160",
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
						"obj-160",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-158",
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
						"obj-164",
						0
					],
					"source": [
						"obj-162",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-164",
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
						"obj-164",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-162",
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
						"obj-168",
						0
					],
					"source": [
						"obj-166",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-168",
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
						"obj-168",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-166",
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
						"obj-172",
						0
					],
					"source": [
						"obj-170",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-172",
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
						"obj-172",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-170",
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
						"obj-176",
						0
					],
					"source": [
						"obj-174",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-176",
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
						"obj-176",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"toggle_ov_fol4",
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
						"obj-174",
						0
					],
					"source": [
						"toggle_ov_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-181",
						0
					],
					"source": [
						"obj-179",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-181",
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
						"obj-181",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-179",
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
						"obj-185",
						0
					],
					"source": [
						"obj-183",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-185",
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
						"obj-185",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-183",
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
						"obj-189",
						0
					],
					"source": [
						"obj-187",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-189",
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
						"obj-189",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-187",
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
						"obj-193",
						0
					],
					"source": [
						"obj-191",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-193",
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
						"obj-193",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-191",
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
						"obj-197",
						0
					],
					"source": [
						"obj-195",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-197",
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
						"obj-197",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-195",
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
						"obj-201",
						0
					],
					"source": [
						"obj-199",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-201",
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
						"obj-201",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-199",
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
						"obj-205",
						0
					],
					"source": [
						"obj-203",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-205",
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
						"obj-205",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-203",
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
						"obj-209",
						0
					],
					"source": [
						"obj-207",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-209",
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
						"obj-209",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-207",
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
						"obj-213",
						0
					],
					"source": [
						"obj-211",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-213",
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
						"obj-213",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-211",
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
						"obj-217",
						0
					],
					"source": [
						"obj-215",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-217",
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
						"obj-217",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-215",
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
						"obj-221",
						0
					],
					"source": [
						"obj-219",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-221",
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
						"obj-221",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-219",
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
						"obj-225",
						0
					],
					"source": [
						"obj-223",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-225",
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
						"obj-225",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-223",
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
						"obj-229",
						0
					],
					"source": [
						"obj-227",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-229",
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
						"obj-229",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-227",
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
						"obj-233",
						0
					],
					"source": [
						"obj-231",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-233",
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
						"obj-233",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-231",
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
						"obj-237",
						0
					],
					"source": [
						"obj-235",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-237",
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
						"obj-237",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-235",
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
						"obj-241",
						0
					],
					"source": [
						"obj-239",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-241",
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
						"obj-241",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-239",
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
						"obj-245",
						0
					],
					"source": [
						"obj-243",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-245",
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
						"obj-245",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-243",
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
						"obj-249",
						0
					],
					"source": [
						"obj-247",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-249",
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
						"obj-249",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-247",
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
						"obj-253",
						0
					],
					"source": [
						"obj-251",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-253",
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
						"obj-253",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-251",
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
						"obj-257",
						0
					],
					"source": [
						"obj-255",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-257",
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
						"obj-257",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-255",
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
						"obj-261",
						0
					],
					"source": [
						"obj-259",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-261",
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
						"obj-261",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-259",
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
						"obj-265",
						0
					],
					"source": [
						"obj-263",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-265",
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
						"obj-265",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-263",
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
						"obj-269",
						0
					],
					"source": [
						"obj-267",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-269",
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
						"obj-269",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-267",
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
						"obj-273",
						0
					],
					"source": [
						"obj-271",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-273",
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
						"obj-273",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-271",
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
						"vibsel_select",
						0
					],
					"source": [
						"obj-275",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vibrato_0",
						0
					],
					"source": [
						"vibsel_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-211",
						0
					],
					"source": [
						"vibsel_msg_vibrato_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrate_0",
						0
					],
					"source": [
						"vibsel_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-215",
						0
					],
					"source": [
						"vibsel_msg_vbrate_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbatk_0",
						0
					],
					"source": [
						"vibsel_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-219",
						0
					],
					"source": [
						"vibsel_msg_vbatk_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrel_0",
						0
					],
					"source": [
						"vibsel_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-223",
						0
					],
					"source": [
						"vibsel_msg_vbrel_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vibrato_1",
						0
					],
					"source": [
						"vibsel_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-211",
						0
					],
					"source": [
						"vibsel_msg_vibrato_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrate_1",
						0
					],
					"source": [
						"vibsel_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-215",
						0
					],
					"source": [
						"vibsel_msg_vbrate_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbatk_1",
						0
					],
					"source": [
						"vibsel_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-219",
						0
					],
					"source": [
						"vibsel_msg_vbatk_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrel_1",
						0
					],
					"source": [
						"vibsel_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-223",
						0
					],
					"source": [
						"vibsel_msg_vbrel_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vibrato_2",
						0
					],
					"source": [
						"vibsel_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-211",
						0
					],
					"source": [
						"vibsel_msg_vibrato_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrate_2",
						0
					],
					"source": [
						"vibsel_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-215",
						0
					],
					"source": [
						"vibsel_msg_vbrate_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbatk_2",
						0
					],
					"source": [
						"vibsel_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-219",
						0
					],
					"source": [
						"vibsel_msg_vbatk_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"vibsel_msg_vbrel_2",
						0
					],
					"source": [
						"vibsel_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-223",
						0
					],
					"source": [
						"vibsel_msg_vbrel_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"prepend_playmode",
						0
					],
					"source": [
						"obj-290",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"poly_js",
						0
					],
					"source": [
						"prepend_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-290",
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
						"obj-295",
						0
					],
					"source": [
						"obj-293",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-295",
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
						"obj-295",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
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
						"obj-299",
						0
					],
					"source": [
						"obj-297",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-299",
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
						"obj-299",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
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
						"obj-303",
						0
					],
					"source": [
						"obj-301",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-303",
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
						"obj-303",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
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
						"obj-307",
						0
					],
					"source": [
						"obj-305",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-307",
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
						"obj-307",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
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
						"obj-311",
						0
					],
					"source": [
						"obj-309",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-311",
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
						"obj-311",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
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
						"obj-315",
						0
					],
					"source": [
						"obj-313",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-315",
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
						"obj-315",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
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
						"obj-319",
						0
					],
					"source": [
						"obj-317",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-319",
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
						"obj-319",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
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
						"obj-323",
						0
					],
					"source": [
						"obj-321",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-323",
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
						"obj-323",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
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
						"obj-327",
						0
					],
					"source": [
						"obj-325",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-327",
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
						"obj-327",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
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
						"obj-331",
						0
					],
					"source": [
						"obj-329",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-331",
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
						"obj-331",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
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
						"obj-335",
						0
					],
					"source": [
						"obj-333",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-335",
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
						"obj-335",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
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
						"obj-339",
						0
					],
					"source": [
						"obj-337",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-339",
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
						"obj-339",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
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
						"tpreset_select",
						0
					],
					"source": [
						"obj-341",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_0",
						0
					],
					"source": [
						"tpreset_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_0",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_1",
						0
					],
					"source": [
						"tpreset_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_2",
						0
					],
					"source": [
						"tpreset_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_3",
						0
					],
					"source": [
						"tpreset_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_4",
						0
					],
					"source": [
						"tpreset_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_5",
						0
					],
					"source": [
						"tpreset_select",
						5
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_root_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-337",
						0
					],
					"source": [
						"tpreset_msg_root_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp1_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-293",
						0
					],
					"source": [
						"tpreset_msg_tp1_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp2_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-297",
						0
					],
					"source": [
						"tpreset_msg_tp2_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp3_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-301",
						0
					],
					"source": [
						"tpreset_msg_tp3_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp4_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-305",
						0
					],
					"source": [
						"tpreset_msg_tp4_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp5_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-309",
						0
					],
					"source": [
						"tpreset_msg_tp5_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp6_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-313",
						0
					],
					"source": [
						"tpreset_msg_tp6_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp7_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-317",
						0
					],
					"source": [
						"tpreset_msg_tp7_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp8_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-321",
						0
					],
					"source": [
						"tpreset_msg_tp8_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp9_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-325",
						0
					],
					"source": [
						"tpreset_msg_tp9_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp10_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-329",
						0
					],
					"source": [
						"tpreset_msg_tp10_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"tpreset_msg_tp11_6",
						0
					],
					"source": [
						"tpreset_select",
						6
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-333",
						0
					],
					"source": [
						"tpreset_msg_tp11_6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-430",
						0
					],
					"source": [
						"obj-428",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-430",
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
						"obj-430",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-428",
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
						"obj-434",
						0
					],
					"source": [
						"obj-432",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-434",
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
						"obj-434",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-432",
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
						"obj-438",
						0
					],
					"source": [
						"obj-436",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-438",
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
						"obj-438",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-436",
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
						"obj-442",
						0
					],
					"source": [
						"obj-440",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"gen_obj",
						0
					],
					"source": [
						"obj-442",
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
						"obj-442",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-440",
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
						"prepend_page",
						0
					],
					"source": [
						"obj-444",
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
						"prepend_page",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_select",
						0
					],
					"source": [
						"obj-444",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d1a",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d1a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d1b",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d1b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d1c",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d1c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_mix1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_mix1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_pan1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_pan1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_q1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_q1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_cf1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_cf1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_fol1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d2a",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d2a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d2b",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d2b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d2c",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d2c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_mix2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_mix2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_pan2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_pan2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_q2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_q2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_cf2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_cf2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_fol2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d3a",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d3a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d3b",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d3b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d3c",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d3c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_mix3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_mix3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_pan3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_pan3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_q3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_q3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_cf3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_cf3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_fol3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d4a",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d4a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d4b",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d4b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_d4c",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_d4c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_mix4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_mix4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_pan4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_pan4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_q4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_q4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_cf4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_cf4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_fol4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_nba",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_nba",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_nbb",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_nbb",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_nbc",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_nbc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_auxdet",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_auxdet",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_auxmix",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_auxmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_transpose",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_transpose",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tune",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tune",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_portamento",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_portamento",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_vibrato",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_vibrato",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_vbrate",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_vbrate",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_vbatk",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_vbatk",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_vbrel",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_vbrel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_bendr",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_bendr",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_attack",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_attack",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_decay",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_decay",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_sustain",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_sustain",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_release",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_release",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_velsens",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_velsens",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_revmix",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_revmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_revsize",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_revsize",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_pshift",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_pshift",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_psmix",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_psmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_level",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_level",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_bank",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_bank",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_vibsel",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_vibsel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_playmode",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp1",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp2",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp3",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp4",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp5",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp6",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp7",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp8",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp9",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp10",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tp11",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tp11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tproot",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tproot",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_tpreset",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_tpreset",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_smod",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_smod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_rmod",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_rmod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_smodsrc",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_smodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_0_rmodsrc",
						0
					],
					"source": [
						"page_select",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_0_rmodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d1a",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d1a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d1b",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d1b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d1c",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d1c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_mix1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_mix1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_pan1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_pan1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_q1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_q1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_cf1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_cf1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_fol1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d2a",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d2a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d2b",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d2b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d2c",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d2c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_mix2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_mix2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_pan2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_pan2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_q2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_q2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_cf2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_cf2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_fol2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d3a",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d3a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d3b",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d3b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d3c",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d3c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_mix3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_mix3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_pan3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_pan3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_q3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_q3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_cf3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_cf3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_fol3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d4a",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d4a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d4b",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d4b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_d4c",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_d4c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_mix4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_mix4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_pan4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_pan4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_q4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_q4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_cf4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_cf4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_fol4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_nba",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_nba",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_nbb",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_nbb",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_nbc",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_nbc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_auxdet",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_auxdet",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_auxmix",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_auxmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_transpose",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_transpose",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tune",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tune",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_portamento",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_portamento",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_vibrato",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_vibrato",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_vbrate",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_vbrate",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_vbatk",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_vbatk",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_vbrel",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_vbrel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_bendr",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_bendr",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_attack",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_attack",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_decay",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_decay",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_sustain",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_sustain",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_release",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_release",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_velsens",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_velsens",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_revmix",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_revmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_revsize",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_revsize",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_pshift",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_pshift",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_psmix",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_psmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_level",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_level",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_bank",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_bank",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_vibsel",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_vibsel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_playmode",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp1",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp2",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp3",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp4",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp5",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp6",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp7",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp8",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp9",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp10",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tp11",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tp11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tproot",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tproot",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_tpreset",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_tpreset",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_smod",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_smod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_rmod",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_rmod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_smodsrc",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_smodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_1_rmodsrc",
						0
					],
					"source": [
						"page_select",
						1
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_1_rmodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d1a",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d1a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d1b",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d1b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d1c",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d1c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_mix1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_mix1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_pan1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_pan1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_q1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_q1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_cf1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_cf1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_fol1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d2a",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d2a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d2b",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d2b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d2c",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d2c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_mix2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_mix2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_pan2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_pan2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_q2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_q2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_cf2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_cf2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_fol2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d3a",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d3a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d3b",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d3b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d3c",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d3c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_mix3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_mix3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_pan3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_pan3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_q3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_q3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_cf3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_cf3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_fol3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d4a",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d4a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d4b",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d4b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_d4c",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_d4c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_mix4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_mix4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_pan4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_pan4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_q4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_q4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_cf4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_cf4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_fol4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_nba",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_nba",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_nbb",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_nbb",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_nbc",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_nbc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_auxdet",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_auxdet",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_auxmix",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_auxmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_transpose",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_transpose",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tune",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tune",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_portamento",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_portamento",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_vibrato",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_vibrato",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_vbrate",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_vbrate",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_vbatk",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_vbatk",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_vbrel",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_vbrel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_bendr",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_bendr",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_attack",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_attack",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_decay",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_decay",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_sustain",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_sustain",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_release",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_release",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_velsens",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_velsens",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_revmix",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_revmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_revsize",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_revsize",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_pshift",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_pshift",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_psmix",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_psmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_level",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_level",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_bank",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_bank",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_vibsel",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_vibsel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_playmode",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp1",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp2",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp3",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp4",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp5",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp6",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp7",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp8",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp9",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp10",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tp11",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tp11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tproot",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tproot",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_tpreset",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_tpreset",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_smod",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_smod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_rmod",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_rmod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_smodsrc",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_smodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_2_rmodsrc",
						0
					],
					"source": [
						"page_select",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_2_rmodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d1a",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d1a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d1b",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d1b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d1c",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d1c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_mix1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_mix1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_pan1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_pan1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_q1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_q1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_cf1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_cf1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_fol1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d2a",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d2a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d2b",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d2b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d2c",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d2c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_mix2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_mix2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_pan2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_pan2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_q2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_q2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_cf2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_cf2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_fol2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d3a",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d3a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d3b",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d3b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d3c",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d3c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_mix3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_mix3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_pan3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_pan3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_q3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_q3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_cf3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_cf3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_fol3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d4a",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d4a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d4b",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d4b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_d4c",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_d4c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_mix4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_mix4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_pan4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_pan4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_q4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_q4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_cf4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_cf4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_fol4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_nba",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_nba",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_nbb",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_nbb",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_nbc",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_nbc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_auxdet",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_auxdet",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_auxmix",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_auxmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_transpose",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_transpose",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tune",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tune",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_portamento",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_portamento",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_vibrato",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_vibrato",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_vbrate",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_vbrate",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_vbatk",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_vbatk",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_vbrel",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_vbrel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_bendr",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_bendr",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_attack",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_attack",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_decay",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_decay",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_sustain",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_sustain",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_release",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_release",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_velsens",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_velsens",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_revmix",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_revmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_revsize",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_revsize",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_pshift",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_pshift",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_psmix",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_psmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_level",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_level",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_bank",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_bank",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_vibsel",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_vibsel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_playmode",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp1",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp2",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp3",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp4",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp5",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp6",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp7",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp8",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp9",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp10",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tp11",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tp11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tproot",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tproot",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_tpreset",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_tpreset",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_smod",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_smod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_rmod",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_rmod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_smodsrc",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_smodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_3_rmodsrc",
						0
					],
					"source": [
						"page_select",
						3
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_3_rmodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d1a",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d1a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d1b",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d1b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d1c",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d1c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_mix1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_mix1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_pan1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_pan1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_q1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_q1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_cf1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_cf1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_fol1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_fol1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d2a",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d2a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d2b",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d2b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d2c",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d2c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_mix2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_mix2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_pan2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_pan2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_q2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_q2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_cf2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_cf2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_fol2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_fol2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d3a",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d3a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d3b",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d3b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d3c",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d3c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_mix3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_mix3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_pan3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_pan3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_q3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_q3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_cf3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_cf3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_fol3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_fol3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d4a",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d4a",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d4b",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d4b",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_d4c",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_d4c",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_mix4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_mix4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_pan4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_pan4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_q4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_q4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_cf4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_cf4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_fol4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_fol4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_nba",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_nba",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_nbb",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_nbb",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_nbc",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_nbc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_auxdet",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_auxdet",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_auxmix",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_auxmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_transpose",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_transpose",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tune",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tune",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_portamento",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_portamento",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_vibrato",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_vibrato",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_vbrate",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_vbrate",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_vbatk",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_vbatk",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_vbrel",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_vbrel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_bendr",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_bendr",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_attack",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_attack",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_decay",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_decay",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_sustain",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_sustain",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_release",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_release",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_velsens",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_velsens",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_revmix",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_revmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_revsize",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_revsize",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_pshift",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_pshift",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_psmix",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_psmix",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_level",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_level",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_bank",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_bank",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_vibsel",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_vibsel",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_playmode",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_playmode",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp1",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp1",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp2",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp2",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp3",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp3",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp4",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp4",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp5",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp5",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp6",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp6",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp7",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp7",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp8",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp8",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp9",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp9",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp10",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp10",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tp11",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tp11",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tproot",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tproot",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_tpreset",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_tpreset",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_smod",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_smod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_rmod",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_rmod",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_smodsrc",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_smodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"page_msg_4_rmodsrc",
						0
					],
					"source": [
						"page_select",
						4
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"thispatcher_obj",
						0
					],
					"source": [
						"page_msg_4_rmodsrc",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-444",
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
						"ctl_route",
						0
					],
					"source": [
						"midiparse_obj",
						2
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"cc_expr",
						0
					],
					"source": [
						"ctl_route",
						0
					]
				}
			},
			{
				"patchline": {
					"destination": [
						"obj-271",
						0
					],
					"source": [
						"cc_expr",
						0
					]
				}
			}
		],
		"dependency_cache": [],
		"latency": 0,
		"autosave": 0
	}
}