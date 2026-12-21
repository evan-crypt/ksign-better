//
//  AppearanceView.swift
//  Feather
//
//  Created by samara on 7.05.2025.
//

import SwiftUI
import NimbleViews

struct AppearanceView: View {
    @AppStorage("Feather.userInterfaceStyle") private var _userIntefacerStyle: Int = UIUserInterfaceStyle.unspecified.rawValue
    
	@AppStorage("Feather.libraryCellAppearance") private var _libraryCellAppearance: Int = 0
	
	private let _libraryCellAppearanceMethods: [String] = [
		.localized("Standard"),
		.localized("Pill")
	]
	
	@AppStorage("Feather.storeCellAppearance") private var _storeCellAppearance: Int = 1
	
	private let _storeCellAppearanceMethods: [String] = [
		.localized("Standard"),
		.localized("Big Description")
	]
	
	@AppStorage("Feather.accentColor") private var _selectedAccentColor: Int = 0
	@StateObject private var accentColorManager = AccentColorManager.shared
	@StateObject private var themeManager = ThemeManager.shared
	
	@AppStorage(NBTheme.backgroundKey) private var _themeBackground: Bool = true
	@AppStorage(NBMotion.animationsKey) private var _animations: Bool = true
	@AppStorage(NBMotion.livingKey) private var _living: Bool = true
	@State private var _isPreviewing = false
	@AppStorage(Cute.key) private var _cuteMode: Bool = false
	@AppStorage(Celebrate.confettiKey) private var _confetti: Bool = true
	@AppStorage(Celebrate.hapticsKey) private var _haptics: Bool = true
	@AppStorage(PixelCat.enabledKey) private var _catOn: Bool = false
	@AppStorage(PixelCat.coatKey) private var _catCoat: Int = 0
	@AppStorage(PixelCat.followKey) private var _catFollows: Bool = true
	@AppStorage(PixelCat.speciesKey) private var _petSpecies: Int = 0
	@AppStorage(PixelCat.countKey) private var _petCount: Int = 1
    
	private let _accentColors: [(name: String, color: Color)] = [
		(.localized("Default"), Color(red: 0x53/255, green: 0x94/255, blue: 0xF7/255)),
		(.localized("Cherry"), Color(red: 0xFF/255, green: 0x8B/255, blue: 0x92/255)),
		(.localized("Red"), .red),
		(.localized("Orange"), .orange),
		(.localized("Yellow"), .yellow),
		(.localized("Green"), .green),
		(.localized("Blue"), .blue),
		(.localized("Purple"), .purple),
		(.localized("Pink"), .pink),
		(.localized("Indigo"), .indigo),
		(.localized("Mint"), .mint),
		(.localized("Cyan"), .cyan),
		(.localized("Teal"), .teal)
	]
	
	private var currentAccentColor: Color {
		accentColorManager.currentAccentColor
	}

    var body: some View {
        NBList(.localized("Appearance")) {
            
            Section {
                Picker(.localized("Appearance"), selection: $_userIntefacerStyle) {
                    ForEach(UIUserInterfaceStyle.allCases.sorted(by: { $0.rawValue < $1.rawValue }), id: \.rawValue) { style in
                        Text(style.label).tag(style.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
			
			NBSection(.localized("Sources")) {
                _storePreview()
				Picker(.localized("Store Cell Appearance"), selection: $_storeCellAppearance) {
					ForEach(_storeCellAppearanceMethods.indices, id: \.description) { index in
						Text(_storeCellAppearanceMethods[index]).tag(index)
					}
				}
				.pickerStyle(.inline)
                .labelsHidden()
			}
			
			NBSection(.localized("Theme")) {
				ThemeGalleryView(selection: $themeManager.theme)
				Toggle(.localized("Flag Background"), isOn: $_themeBackground)
					.disabled(themeManager.theme == .none)
			} footer: {
				Text(.localized("Themes color Ksign's own headers, buttons, progress bars and backgrounds with the flag. Built-in iOS controls like toggles use the theme's main color."))
			}
			
			NBSection(.localized("Motion")) {
				Toggle(isOn: $_animations) {
					Label(.localized("Animations"), systemImage: "wand.and.rays")
				}
				Toggle(isOn: $_living) {
					Label(.localized("Moving Background"), systemImage: "water.waves")
				}
				.disabled(!_animations || !_themeBackground || themeManager.theme == .none)
				Button(.localized("Preview Signing Animation"), systemImage: "play.circle") {
					_isPreviewing = true
				}
			} footer: {
				Text(.localized("The moving background needs a theme with Flag Background on, and pauses in Low Power Mode. All of this follows the Reduce Motion setting on your device."))
			}
			
			NBSection(.localized("Personality")) {
				Toggle(isOn: $_cuteMode) {
					Label(.localized(":3 Mode"), systemImage: "face.smiling")
				}
				Toggle(isOn: $_confetti) {
					Label(.localized("Confetti"), systemImage: "sparkles")
				}
				Toggle(isOn: $_haptics) {
					Label(.localized("Haptic Boop"), systemImage: "hand.tap")
				}
				Button(.localized("Preview Celebration"), systemImage: "wand.and.stars") {
					Celebrate.fire()
				}
			} footer: {
				Text(.localized(":3 Mode makes messages cuter. Screens update as you open them. Confetti and the boop play after signing or installing."))
			}
			
			NBSection(.localized("Pixel Pets")) {
				Toggle(isOn: $_catOn) {
					Label(.localized("Show Pixel Pets"), systemImage: "pawprint")
				}
				if _catOn {
					Picker(.localized("Pet"), selection: $_petSpecies) {
						ForEach(PetSpecies.allCases) { species in
							Text(species.name).tag(species.rawValue)
						}
						Text(.localized("Mix")).tag(PixelCat.mixValue)
					}
					Stepper(value: $_petCount, in: 1...3) {
						Text(verbatim: String.localized("How Many: %lld", arguments: Int64(max(_petCount, 1))))
					}
					if _petSpecies == PetSpecies.cat.rawValue || _petSpecies == PixelCat.mixValue {
						Picker(.localized("Cat Fur"), selection: $_catCoat) {
							ForEach(CatCoat.allCases) { coat in
								Text(coat.name).tag(coat.rawValue)
							}
						}
					}
					Toggle(isOn: $_catFollows) {
						Label(.localized("Run to Your Taps"), systemImage: "hand.point.up.left")
					}
				}
			} footer: {
				Text(.localized("Little pixel pets that wander around the screen, nap and groom. Tap one to pet it, or drag it somewhere else."))
			}
			
			NBSection(.localized("Accent Color")) {
				_accentColorPreview()
				Picker(.localized("Accent Color"), selection: $_selectedAccentColor) {
					ForEach(_accentColors.indices, id: \.description) { index in
						HStack {
							Circle()
								.fill(_accentColors[index].color)
								.frame(width: 20, height: 20)
							Text(_accentColors[index].name)
						}
						.tag(index)
					}
				}
				.pickerStyle(.inline)
				.labelsHidden()
				.disabled(themeManager.theme != .none)
			} footer: {
				if themeManager.theme != .none {
					Text(.localized("The theme's color is used while a theme is on."))
				}
			}
		}
		.sheet(isPresented: $_isPreviewing) {
			SignStagePreview()
				.presentationDetents([.medium])
				.presentationDragIndicator(.visible)
		}
        .onChange(of: _userIntefacerStyle) { value in
            if let style = UIUserInterfaceStyle(rawValue: value) {
                UIApplication.topViewController()?.view.window?.overrideUserInterfaceStyle = style
            }
        }
		.onChange(of: _catOn) { _ in
			PixelCat.shared.update()
		}
		.onChange(of: _catCoat) { _ in
			PixelCat.shared.refreshCoat()
		}
		.onChange(of: _petSpecies) { _ in
			PixelCat.shared.update()
		}
		.onChange(of: _petCount) { _ in
			PixelCat.shared.update()
		}
		.onChange(of: themeManager.theme) { _ in
			PixelCat.shared.refreshCoat()
		}
		.onChange(of: _selectedAccentColor) { _ in
			accentColorManager.updateGlobalTintColor()
		}
    }
	
	@ViewBuilder
	private func _libraryPreview() -> some View {
		HStack(spacing: 9) {
			Image(uiImage: (UIImage(named: Bundle.main.iconFileName ?? ""))! )
				.appIconStyle(size: 57)
			
			NBTitleWithSubtitleView(
				title: Bundle.main.name,
				subtitle: "\(Bundle.main.version) • \(Bundle.main.bundleIdentifier ?? "")",
				linelimit: 0
			)
			
			FRExpirationPillView(
				title: .localized("Install"),
				showOverlay: _libraryCellAppearance == 0,
				expiration: Date.now.expirationInfo()
			).animation(.spring, value: _libraryCellAppearance)
		}
	}
    
    @ViewBuilder
    private func _storePreview() -> some View {
        VStack {
            HStack(spacing: 9) {
                Image(uiImage: (UIImage(named: Bundle.main.iconFileName ?? ""))! )
                    .appIconStyle(size: 57)
                
                NBTitleWithSubtitleView(
                    title: Bundle.main.name,
                    subtitle: "\(Bundle.main.version) • " + .localized("An awesome application"),
                    linelimit: 0
                )
            }
            
            if _storeCellAppearance != 0 {
                Text(.localized("An awesome application"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(18)
                    .padding(.top, 2)
            }
        }
        .animation(.spring, value: _storeCellAppearance)
    }
	
	@ViewBuilder
	private func _accentColorPreview() -> some View {
		HStack(spacing: 9) {
			Circle()
				.fill(currentAccentColor)
				.frame(width: 57, height: 57)
			
			NBTitleWithSubtitleView(
				title: .localized("Accent Color"),
				subtitle: .localized("This is the current accent color"),
				linelimit: 0
			)
		}
	}
}
