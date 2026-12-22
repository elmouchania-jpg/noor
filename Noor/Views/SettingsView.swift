import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var healthService: HealthService
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @Environment(\.dismiss) private var dismiss

    private var methodName: String {
        UserSettings.prayerMethods.first(where: { $0.id == store.settings.prayerMethod })?.name
            ?? "Muslim World League"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SectionHeader("Profiel")
                    NoorCard {
                        FormField("Je naam") {
                            TextField("Vriend", text: $store.settings.name)
                        }
                    }

                    SectionHeader("Jouw doelen")
                    NoorCard {
                        VStack(spacing: 12) {
                            FormField("Caloriedoel") {
                                Stepper(value: $store.settings.calorieGoal, in: 1000...6000, step: 50) {
                                    Text("\(store.settings.calorieGoal) kcal per dag")
                                }
                            }

                            FormField("Eiwitdoel") {
                                Stepper(value: $store.settings.proteinGoal, in: 40...300, step: 5) {
                                    Text("\(Int(store.settings.proteinGoal)) g per dag")
                                }
                            }

                            FormField("Stappendoel") {
                                Stepper(value: $store.settings.stepGoal, in: 1000...30000, step: 500) {
                                    Text("\(NoorFormat.number(store.settings.stepGoal)) stappen per dag")
                                }
                            }

                            FormField("Maandbudget") {
                                Stepper(value: $store.settings.monthlyBudget, in: 50...5000, step: 25) {
                                    Text(NoorFormat.currency(store.settings.monthlyBudget))
                                }
                            }

                            FormField("Quran per dag") {
                                Stepper(value: $store.settings.quranDailyGoal, in: 1...50, step: 1) {
                                    Text("\(store.settings.quranDailyGoal) ayat")
                                }
                            }

                            FormField("Standaard focussessie") {
                                Stepper(value: $store.settings.focusMinutes, in: 10...120, step: 5) {
                                    Text("\(store.settings.focusMinutes) minuten")
                                }
                            }
                        }
                    }

                    SectionHeader("Gebedstijden")
                    NoorCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Berekeningsmethode")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(NoorTheme.inkSoft)

                            Menu {
                                ForEach(UserSettings.prayerMethods.indices, id: \.self) { index in
                                    let method = UserSettings.prayerMethods[index]
                                    Button {
                                        store.settings.prayerMethod = method.id
                                    } label: {
                                        if method.id == store.settings.prayerMethod {
                                            Label(method.name, systemImage: "checkmark")
                                        } else {
                                            Text(method.name)
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(methodName)
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(NoorTheme.ink)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(NoorTheme.inkSoft)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color(hex: 0xF7F3EB))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }

                            Text("Noor gebruikt je locatie voor de gebedstijden. Zonder locatie rekent Noor met Amsterdam. De tijden komen van api.aladhan.com.")
                                .font(.system(size: 12))
                                .foregroundStyle(NoorTheme.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    SectionHeader("Koppelingen")
                    NoorCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 12) {
                                IconBadge(icon: "heart.fill", tint: NoorTheme.coral, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Apple Health")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(NoorTheme.ink)
                                    Text(healthService.isAuthorized
                                         ? "Noor leest je stappen van vandaag."
                                         : "Koppel Health om je stappen te zien.")
                                        .font(.system(size: 12))
                                        .foregroundStyle(NoorTheme.inkSoft)
                                }
                                Spacer(minLength: 4)
                                if healthService.isAuthorized {
                                    TagView(text: "Gekoppeld", icon: "checkmark", tint: NoorTheme.emerald)
                                }
                            }

                            if !healthService.isAuthorized {
                                Button {
                                    Task {
                                        await healthService.requestAccessAndRefresh()
                                    }
                                } label: {
                                    Label("Koppel Apple Health", systemImage: "heart.text.square.fill")
                                }
                                .buttonStyle(SecondaryButtonStyle(tint: NoorTheme.coral))
                            }

                            Divider().overlay(NoorTheme.line)

                            HStack(alignment: .top, spacing: 12) {
                                IconBadge(icon: "shield.lefthalf.filled", tint: NoorTheme.emerald, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Schermtijd-blokkade")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(NoorTheme.ink)
                                    Text(ScreenTimeManager.isSupported
                                         ? (screenTime.isShielding
                                            ? "De blokkade is nu actief voor je gekozen apps."
                                            : "Family Controls is ingeschakeld. Kies je apps in Focus.")
                                         : "Niet ingeschakeld in deze build. Apple moet de Family Controls-toestemming voor Noor goedkeuren.")
                                        .font(.system(size: 12))
                                        .foregroundStyle(NoorTheme.inkSoft)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    SectionHeader("Over Noor")
                    NoorCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Noor brengt je dag, geloof, voeding, geld en focus op één plek.")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(NoorTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Je gegevens blijven op dit toestel. De Quran-tekst en Nederlandse vertaling (Leemhuis) komen van api.alquran.cloud.")
                                .font(.system(size: 12))
                                .foregroundStyle(NoorTheme.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Versie 1.0")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(NoorTheme.inkSoft.opacity(0.8))
                                .padding(.top, 2)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(NoorBackground())
            .navigationTitle("Instellingen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Klaar") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.pine)
                }
            }
        }
    }
}
