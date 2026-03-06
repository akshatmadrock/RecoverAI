import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @AppStorage("hasCompletedOnboarding") private var onboardingDone = false

    var hasCompletedOnboarding: Bool {
        // Check both SwiftData AND UserDefaults (belt + suspenders)
        onboardingDone || (profiles.first?.hasCompletedOnboarding ?? false)
    }

    var body: some View {
        if hasCompletedOnboarding {
            MainTabView()
        } else {
            OnboardingView()
        }
    }
}

struct MainTabView: View {
    @Query private var profiles: [UserProfile]

    private var showCycleTab: Bool {
        profiles.first?.tracksMenstrualCycle ?? false
    }

    var body: some View {
        TabView {
            VerdictView()
                .tabItem {
                    Label("Verdict", systemImage: "heart.text.clipboard.fill")
                }

            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            CheckInView()
                .tabItem {
                    Label("Check In", systemImage: "bubble.left.fill")
                }

            BodyHeatmapView()
                .tabItem {
                    Label("Body", systemImage: "figure.stand")
                }

            MoreTabView(showCycleTab: showCycleTab)
                .tabItem {
                    Label("More", systemImage: "ellipsis.circle.fill")
                }
        }
        .tint(.accentColor)
    }
}

struct MoreTabView: View {
    let showCycleTab: Bool

    var body: some View {
        NavigationStack {
            List {
                Section("Tracking") {
                    NavigationLink {
                        InsightsView()
                    } label: {
                        Label("Insights", systemImage: "chart.bar.fill")
                    }

                    NavigationLink {
                        MentalHealthView()
                    } label: {
                        Label("Mental Health", systemImage: "brain.head.profile.fill")
                    }

                    if showCycleTab {
                        NavigationLink {
                            CycleTrackingView()
                        } label: {
                            Label("Cycle Tracking", systemImage: "calendar.circle.fill")
                        }
                    }
                }

                Section("Account") {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        Label("Profile", systemImage: "person.fill")
                    }
                }
            }
            .navigationTitle("More")
        }
    }
}
