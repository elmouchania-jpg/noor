import SwiftUI

struct QuranView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var quranService: QuranService
    @Environment(\.dismiss) private var dismiss

    @State private var currentSurah = 1
    @State private var showPicker = false

    private var summary: SurahSummary? {
        quranService.surahSummary(currentSurah)
            ?? (currentSurah == 1 ? QuranService.fallbackAlFatihaHeader : nil)
    }

    private var ayahs: [QuranAyah] {
        quranService.cache[currentSurah] ?? []
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    progressCard

                    if let summary {
                        surahHeader(summary)
                    }

                    if ayahs.isEmpty && (quranService.isLoading || quranService.errorMessage == nil) {
                        loadingCard
                    } else if ayahs.isEmpty {
                        EmptyStateCard(
                            icon: "wifi.exclamationmark",
                            title: "Surah niet geladen",
                            message: quranService.errorMessage ?? "De surah kon niet worden geladen. Controleer je internetverbinding.",
                            actionTitle: "Probeer opnieuw",
                            action: {
                                Task {
                                    await quranService.loadSurah(currentSurah, force: true)
                                }
                            }
                        )
                    } else {
                        if let error = quranService.errorMessage {
                            Text(error)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(NoorTheme.coral)
                        }
                        VStack(spacing: 12) {
                            ForEach(ayahs) { ayah in
                                AyahCard(ayah: ayah, surah: currentSurah)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            .background(NoorBackground())
            .navigationTitle("Quran")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Klaar") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.pine)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showPicker = true
                    } label: {
                        Label("Kies surah", systemImage: "list.bullet")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(NoorTheme.pine)
                    }
                    .accessibilityLabel("Kies surah")
                }
            }
            .sheet(isPresented: $showPicker) {
                SurahPickerView { number in
                    selectSurah(number)
                }
            }
            .task {
                store.refreshDailyQuranIfNeeded()
                let last = store.quran.lastSurah
                if last != currentSurah {
                    currentSurah = last
                }
                await quranService.loadSurahList()
                await quranService.loadSurah(currentSurah)
            }
        }
    }

    private var progressCard: some View {
        let goal = max(1, store.settings.quranDailyGoal)
        let read = store.quran.versesReadToday

        return NoorCard {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 12) {
                    IconBadge(icon: "book.closed.fill", tint: NoorTheme.gold, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Jouw leesdoel")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text("\(read) van \(goal) ayat vandaag")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    Spacer(minLength: 4)
                    if read >= goal {
                        TagView(text: "Gehaald", icon: "checkmark", tint: NoorTheme.emerald)
                    }
                }

                ProgressBar(value: Double(read) / Double(goal), tint: NoorTheme.gold, height: 7)

                Button {
                    selectSurah(store.quran.lastSurah)
                } label: {
                    Label("Verder lezen: surah \(store.quran.lastSurah), ayah \(store.quran.lastAyah)", systemImage: "bookmark.fill")
                }
                .buttonStyle(SecondaryButtonStyle(tint: NoorTheme.pine))
            }
        }
    }

    private func surahHeader(_ summary: SurahSummary) -> some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [Color(hex: 0x0B3F35), NoorTheme.pine, NoorTheme.emerald],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.white.opacity(0.055))
                .frame(width: 180, height: 180)
                .offset(x: 70, y: -85)

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SURAH \(summary.number)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(0.9)
                            .foregroundStyle(Color.white.opacity(0.7))
                        Text(summary.englishName)
                            .font(.system(size: 27, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(summary.englishNameTranslation)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.76))
                    }
                    Spacer(minLength: 4)
                    Text(summary.name)
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(NoorTheme.goldSoft)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                HStack(spacing: 14) {
                    Label("\(summary.numberOfAyahs) ayat", systemImage: "text.alignleft")
                    Label(summary.revelationText, systemImage: "mappin.and.ellipse")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.85))
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: NoorTheme.pine.opacity(0.2), radius: 16, x: 0, y: 8)
    }

    private var loadingCard: some View {
        NoorCard {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(NoorTheme.pine)
                Text("Surah laden...")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .center)
        }
    }

    private func selectSurah(_ number: Int) {
        currentSurah = number
        Task {
            await quranService.loadSurah(number)
        }
    }
}

struct AyahCard: View {
    @EnvironmentObject private var store: AppStore

    let ayah: QuranAyah
    let surah: Int

    private var isRead: Bool {
        store.isAyahRead(surah: surah, ayah: ayah.numberInSurah)
    }

    var body: some View {
        NoorCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("AYAH \(ayah.numberInSurah)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(NoorTheme.gold)
                    Spacer()
                    Button {
                        store.toggleAyahRead(surah: surah, ayah: ayah.numberInSurah)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isRead ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 13, weight: .semibold))
                            Text(isRead ? "Gelezen" : "Markeer")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(isRead ? NoorTheme.emerald : NoorTheme.inkSoft)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background((isRead ? NoorTheme.emerald : NoorTheme.inkSoft).opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isRead ? "Markeer als niet gelezen" : "Markeer als gelezen")
                }

                Text(ayah.arabic)
                    .font(.system(size: 25, weight: .regular))
                    .foregroundStyle(NoorTheme.ink)
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(10)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                    .textSelection(.enabled)

                Divider()
                    .overlay(NoorTheme.line)

                Text(ayah.translation)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
    }
}

struct SurahPickerView: View {
    @EnvironmentObject private var quranService: QuranService
    @Environment(\.dismiss) private var dismiss

    let onSelect: (Int) -> Void

    @State private var searchText = ""

    private var filtered: [SurahSummary] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return quranService.surahs }
        return quranService.surahs.filter { surah in
            let haystack = "\(surah.number) \(surah.englishName) \(surah.englishNameTranslation) \(surah.name)".lowercased()
            return haystack.contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if quranService.surahs.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(NoorTheme.pine)
                        Text("Surahs laden...")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filtered.isEmpty {
                    VStack(spacing: 12) {
                        IconBadge(icon: "magnifyingglass", tint: NoorTheme.inkSoft, size: 46)
                        Text("Geen surah gevonden")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text("Probeer een andere naam of een nummer.")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filtered) { surah in
                            Button {
                                onSelect(surah.number)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Text("\(surah.number)")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(NoorTheme.pine)
                                        .frame(width: 34, height: 34)
                                        .background(NoorTheme.mint)
                                        .clipShape(Circle())

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(surah.englishName)
                                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                                            .foregroundStyle(NoorTheme.ink)
                                            .lineLimit(1)
                                        Text(surah.englishNameTranslation)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(NoorTheme.inkSoft)
                                            .lineLimit(1)
                                    }

                                    Spacer(minLength: 6)

                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("\(surah.numberOfAyahs) ayat")
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundStyle(NoorTheme.inkSoft)
                                        Text(surah.revelationText)
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(NoorTheme.inkSoft.opacity(0.8))
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .shadow(color: Color.black.opacity(0.035), radius: 6, x: 0, y: 2)
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(NoorBackground())
            .navigationTitle("Kies surah")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Zoek op naam of nummer")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") {
                        dismiss()
                    }
                    .foregroundStyle(NoorTheme.pine)
                }
            }
            .task {
                await quranService.loadSurahList()
            }
        }
    }
}
