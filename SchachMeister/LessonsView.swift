import SwiftUI

struct LessonsView: View {
    @EnvironmentObject var progress: ProgressStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(LessonData.all.count) Lektionen in \(LessonData.chapters.count) Kapiteln. Jede Lektion wird dir von der männlichen Stimme vorgelesen. Der Text steht immer unten, nie im Brett.")
                        .foregroundColor(.white.opacity(0.85))
                    ForEach(LessonData.chapters, id: \.self) { chapter in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(chapter)
                                .font(.title3.bold()).foregroundColor(Theme.accent)
                            ForEach(LessonData.all.filter { $0.chapter == chapter }) { lesson in
                                NavigationLink {
                                    LessonDetailView(lesson: lesson)
                                } label: {
                                    Card {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(lesson.title)
                                                    .font(.headline).foregroundColor(.white)
                                                    .multilineTextAlignment(.leading)
                                                Text("Ca. \(lesson.minutes) Minuten · +30 XP")
                                                    .font(.subheadline).foregroundColor(.white.opacity(0.75))
                                            }
                                            Spacer()
                                            if progress.isLessonDone(lesson.id) {
                                                Text("✅")
                                            } else {
                                                Image(systemName: "chevron.right")
                                                    .foregroundColor(Theme.accent)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Lernen")
        }
    }
}

struct LessonDetailView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore
    var lesson: Lesson

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(lesson.chapter.uppercased())
                            .font(.caption.bold()).foregroundColor(Theme.accent)
                        Text(lesson.title)
                            .font(.title2.bold()).foregroundColor(.white)
                        Text(lesson.body)
                            .foregroundColor(.white)
                            .font(.body)
                        Divider().background(Color.white.opacity(0.3))
                        Text("⭐ Merksatz: \(lesson.keyPoint)")
                            .font(.headline).foregroundColor(Theme.accent)
                        Text("✏️ Deine Aufgabe: \(lesson.task)")
                            .foregroundColor(.white.opacity(0.9))
                    }
                }
                SpeechBar()
                HStack(spacing: 10) {
                    Button("🔊 Lektion vorlesen") {
                        speech.speakNow("\(lesson.title). \(lesson.body) Merksatz: \(lesson.keyPoint) Deine Aufgabe: \(lesson.task)")
                    }
                    Button(progress.isLessonDone(lesson.id) ? "✅ Geschafft" : "Lektion abschließen") {
                        progress.completeLesson(lesson.id)
                        speech.say("Lektion geschafft: \(lesson.title). Du hast 30 XP bekommen. Merke dir: \(lesson.keyPoint)")
                    }
                    .disabled(progress.isLessonDone(lesson.id))
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundColor(.black)
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            speech.say("\(lesson.title). \(lesson.body) Merksatz: \(lesson.keyPoint)")
        }
    }
}
