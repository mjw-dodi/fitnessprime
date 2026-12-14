import Foundation

// MARK: - Coach's Quiz
// Original scenario questions built on widely taught strength and conditioning
// principles. Each option carries its own feedback so a wrong pick still teaches.

enum CoachTopic: String, CaseIterable, Codable, Identifiable {
    case selection = "Exercise Selection"
    case order = "Exercise Order"
    case loading = "Sets, Reps & Rest"
    case progression = "Progression"
    case recovery = "Recovery & Planning"
    case safety = "Technique & Safety"
    case olderAdults = "Coaching Over 50"
    case endurance = "Strength + Endurance"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .selection: return "list.bullet.clipboard"
        case .order: return "arrow.up.arrow.down"
        case .loading: return "scalemass"
        case .progression: return "chart.line.uptrend.xyaxis"
        case .recovery: return "bed.double"
        case .safety: return "checkmark.shield"
        case .olderAdults: return "figure.walk"
        case .endurance: return "figure.run"
        }
    }
}

struct CoachOption: Identifiable {
    let id = UUID()
    let text: String
    let isBest: Bool
    let feedback: String
}

struct CoachQuestion: Identifiable {
    let id: String
    let topic: CoachTopic
    let scenario: String
    let prompt: String
    let options: [CoachOption]
    /// The one-line rule a trainer should carry away.
    let principle: String
}

// MARK: - Progress Store

struct CoachTopicStats: Codable {
    var answered = 0
    var correct = 0
}

@MainActor
final class CoachQuizStore: ObservableObject {
    @Published private(set) var stats: [String: CoachTopicStats] = [:]
    @Published private(set) var masteredIDs: Set<String> = []

    private let statsKey = "fitnessprime.coachquiz.stats"
    private let masteredKey = "fitnessprime.coachquiz.mastered"

    init() {
        if let data = UserDefaults.standard.data(forKey: statsKey),
           let saved = try? JSONDecoder().decode([String: CoachTopicStats].self, from: data) {
            stats = saved
        }
        masteredIDs = Set(UserDefaults.standard.stringArray(forKey: masteredKey) ?? [])
    }

    var totalAnswered: Int { stats.values.reduce(0) { $0 + $1.answered } }
    var totalCorrect: Int { stats.values.reduce(0) { $0 + $1.correct } }

    func stats(for topic: CoachTopic) -> CoachTopicStats {
        stats[topic.rawValue] ?? CoachTopicStats()
    }

    func record(_ question: CoachQuestion, correct: Bool) {
        var topicStats = stats(for: question.topic)
        topicStats.answered += 1
        if correct {
            topicStats.correct += 1
            masteredIDs.insert(question.id)
        }
        stats[question.topic.rawValue] = topicStats
        save()
    }

    /// A round of questions, favouring ones not yet answered correctly.
    func nextRound(count: Int = 5) -> [CoachQuestion] {
        let fresh = CoachQuestionBank.all.filter { !masteredIDs.contains($0.id) }.shuffled()
        let seen = CoachQuestionBank.all.filter { masteredIDs.contains($0.id) }.shuffled()
        return Array((fresh + seen).prefix(count))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(stats) {
            UserDefaults.standard.set(data, forKey: statsKey)
        }
        UserDefaults.standard.set(Array(masteredIDs), forKey: masteredKey)
    }
}

// MARK: - Question Bank

enum CoachQuestionBank {
    static let all: [CoachQuestion] = [
        CoachQuestion(
            id: "sel-1", topic: .selection,
            scenario: "A 54-year-old client wants to get up from the floor and out of chairs more easily. He has 30 minutes, twice a week.",
            prompt: "Which exercise earns the first slot in his program?",
            options: [
                CoachOption(text: "Leg extension machine", isBest: false,
                            feedback: "It strengthens the quads, but seated and one joint at a time. It doesn't practise the standing-up pattern he actually wants."),
                CoachOption(text: "Sit-to-stand squat to a box", isBest: true,
                            feedback: "It trains the exact movement he wants to improve, uses hips, knees and trunk together, and the box height scales as he gets stronger."),
                CoachOption(text: "Seated calf raise", isBest: false,
                            feedback: "Useful later, but calves are not what limits getting out of a chair."),
                CoachOption(text: "Biceps curl", isBest: false,
                            feedback: "Unrelated to the goal. With only 60 minutes a week, every slot has to serve the goal."),
            ],
            principle: "Specificity: choose the exercise that most resembles the task the client wants to get better at."
        ),
        CoachQuestion(
            id: "sel-2", topic: .selection,
            scenario: "A beginner has three 40-minute sessions a week and wants general strength.",
            prompt: "How should most of the exercise list be built?",
            options: [
                CoachOption(text: "Mostly multi-joint moves: squat, push, pull, hinge", isBest: true,
                            feedback: "Multi-joint exercises train the most muscle per minute and build coordination a beginner needs. Add a few single-joint moves if time allows."),
                CoachOption(text: "Mostly single-joint moves so each muscle is isolated", isBest: false,
                            feedback: "Isolation work is slower per unit of time and skips the coordination that compound lifts teach."),
                CoachOption(text: "A different random set of exercises every session", isBest: false,
                            feedback: "Beginners improve fastest by repeating the same movements. Constant change means he never practises anything enough to get good at it."),
            ],
            principle: "Build the program around multi-joint exercises; single-joint work is the supporting act."
        ),
        CoachQuestion(
            id: "sel-3", topic: .selection,
            scenario: "A client's program has bench press, push-ups, overhead press and triceps pushdowns. Nothing else for the upper body.",
            prompt: "What is the most important change?",
            options: [
                CoachOption(text: "Add a fifth pressing exercise for variety", isBest: false,
                            feedback: "More pressing deepens the imbalance that is already there."),
                CoachOption(text: "Add rows and pull-downs to balance the pressing", isBest: true,
                            feedback: "Every exercise listed pushes. Pulling work for the upper back keeps the shoulders balanced and is the obvious gap."),
                CoachOption(text: "Replace push-ups with heavier bench press", isBest: false,
                            feedback: "That changes the load but still leaves the upper back untrained."),
            ],
            principle: "Muscle balance: match pushing with pulling, and front-of-body work with back-of-body work."
        ),
        CoachQuestion(
            id: "ord-1", topic: .order,
            scenario: "Today's session contains biceps curls, back squats, medicine-ball throws and leg curls.",
            prompt: "What order should they go in?",
            options: [
                CoachOption(text: "Curls, leg curls, squats, throws", isBest: false,
                            feedback: "This puts the fastest and heaviest work last, when the client is most tired. Speed and technique both suffer."),
                CoachOption(text: "Throws, squats, leg curls, curls", isBest: true,
                            feedback: "Explosive work first while fresh, then the big multi-joint lift, then the single-joint assistance work."),
                CoachOption(text: "Squats, curls, throws, leg curls", isBest: false,
                            feedback: "Close, but power work belongs before heavy strength work. Throwing after squats means slower throws."),
            ],
            principle: "Order: power exercises, then multi-joint strength, then single-joint assistance."
        ),
        CoachQuestion(
            id: "ord-2", topic: .order,
            scenario: "A client is short on time. You want to keep the work quality high while trimming rest.",
            prompt: "Which pairing lets one muscle group rest while the other works?",
            options: [
                CoachOption(text: "Bench press then push-ups", isBest: false,
                            feedback: "Same muscles back to back. The second exercise suffers badly from fatigue."),
                CoachOption(text: "Bench press then seated row", isBest: true,
                            feedback: "Chest and upper back oppose each other, so each rests while the other works. Good quality in less time."),
                CoachOption(text: "Squat then lunge", isBest: false,
                            feedback: "Both hammer the same leg muscles. Fine for a deliberate fatigue block, poor for keeping quality high."),
            ],
            principle: "Alternate push with pull, or upper with lower, to save time without sacrificing quality."
        ),
        CoachQuestion(
            id: "load-1", topic: .loading,
            scenario: "An experienced lifter's goal is maximal strength in the squat.",
            prompt: "Which prescription fits best?",
            options: [
                CoachOption(text: "3 sets of 15 with 45 seconds rest", isBest: false,
                            feedback: "High reps and short rest build muscular endurance. The load is too light to drive maximal strength."),
                CoachOption(text: "4 sets of 4 heavy reps with 3 minutes rest", isBest: true,
                            feedback: "Heavy loads for six or fewer reps, with two to five minutes of rest so each set is truly heavy, is the strength recipe."),
                CoachOption(text: "3 sets of 10 with 60 seconds rest", isBest: false,
                            feedback: "A solid muscle-building prescription, but moderate loads and short rest are not the fastest route to maximal strength."),
            ],
            principle: "Strength: heavy loads, 6 reps or fewer, 2 to 5 minutes rest."
        ),
        CoachQuestion(
            id: "load-2", topic: .loading,
            scenario: "A client wants visibly more muscle on his arms and shoulders.",
            prompt: "Which prescription is the usual starting point?",
            options: [
                CoachOption(text: "6 to 12 reps, moderate load, 30 to 90 seconds rest", isBest: true,
                            feedback: "Moderate loads, moderate reps and shorter rests pack in a lot of quality volume, which is what drives muscle growth."),
                CoachOption(text: "1 to 3 reps, maximal load, 5 minutes rest", isBest: false,
                            feedback: "Great for peak strength, but total volume is too low to be the main muscle-building approach."),
                CoachOption(text: "25 reps or more with very light weights", isBest: false,
                            feedback: "That mostly trains endurance unless every set is pushed very hard, and it is an inefficient way to work."),
            ],
            principle: "Muscle growth: 6 to 12 reps, moderate loads, 30 to 90 seconds rest."
        ),
        CoachQuestion(
            id: "load-3", topic: .loading,
            scenario: "During heavy sets of 5 on the deadlift, your client wants to cut rest to 45 seconds 'to keep the heart rate up'.",
            prompt: "What do you tell him?",
            options: [
                CoachOption(text: "Good idea, shorter rest always means a better workout", isBest: false,
                            feedback: "Short rest on heavy lifts forces lighter weights or sloppy reps. It trades the goal for a feeling of effort."),
                CoachOption(text: "Keep the longer rest so each heavy set stays heavy and clean", isBest: true,
                            feedback: "Heavy strength work needs near-full recovery between sets. Save short rests for lighter conditioning work."),
                CoachOption(text: "Drop the weight by half and rest 45 seconds", isBest: false,
                            feedback: "That turns a strength session into an endurance session. Fine on another day, but not what this session is for."),
            ],
            principle: "Rest length follows the goal: the heavier the work, the longer the rest."
        ),
        CoachQuestion(
            id: "prog-1", topic: .progression,
            scenario: "A client is assigned 3 sets of 10 on the dumbbell press. For two sessions in a row he has managed 12 reps on the last set.",
            prompt: "What is the right next step?",
            options: [
                CoachOption(text: "Keep the same weight for another month to be safe", isBest: false,
                            feedback: "He has shown he has outgrown the load. Staying put means the body has no reason to adapt."),
                CoachOption(text: "Raise the load a small step next session", isBest: true,
                            feedback: "Two extra reps on the last set, two sessions running, is the classic signal to add a small amount of weight."),
                CoachOption(text: "Double the weight to make up for lost time", isBest: false,
                            feedback: "Big jumps break technique and invite injury. Progress in small steps."),
            ],
            principle: "The 2-for-2 rule: two extra reps in the last set for two sessions in a row means add load."
        ),
        CoachQuestion(
            id: "prog-2", topic: .progression,
            scenario: "A client has done the identical workout, same weights and reps, for six months and says progress has stalled.",
            prompt: "What is the most likely cause?",
            options: [
                CoachOption(text: "He needs a new supplement", isBest: false,
                            feedback: "Nothing in a bottle replaces a training stimulus that has stopped changing."),
                CoachOption(text: "The training has stopped challenging him", isBest: true,
                            feedback: "The body adapts to a demand and then stops. Load, reps, sets or exercise difficulty must rise over time."),
                CoachOption(text: "He is training too often", isBest: false,
                            feedback: "Possible in other cases, but an unchanged routine for six months points squarely at a missing challenge."),
            ],
            principle: "Progressive overload: the demand has to keep rising for progress to continue."
        ),
        CoachQuestion(
            id: "prog-3", topic: .progression,
            scenario: "A client cannot yet do a full push-up from the floor with good form.",
            prompt: "What is the best starting version?",
            options: [
                CoachOption(text: "Floor push-ups with a sagging back until he gets stronger", isBest: false,
                            feedback: "Practising a broken pattern makes the broken pattern permanent."),
                CoachOption(text: "Incline push-ups with hands on a bench", isBest: true,
                            feedback: "Raising the hands reduces the load while keeping the full-body plank position. Lower the incline as he improves."),
                CoachOption(text: "Skip push-ups entirely", isBest: false,
                            feedback: "Avoiding the movement means it never improves. Regress it instead."),
            ],
            principle: "Regress the exercise, not the standard: find the version he can do well, then progress."
        ),
        CoachQuestion(
            id: "rec-1", topic: .recovery,
            scenario: "A client did a hard lower-body session on Monday and wants to repeat the same heavy session on Tuesday.",
            prompt: "What is the better plan?",
            options: [
                CoachOption(text: "Repeat it Tuesday, more is better", isBest: false,
                            feedback: "The muscles have not recovered. Tuesday's session will be weaker and adds fatigue with little benefit."),
                CoachOption(text: "Train upper body Tuesday, legs again Wednesday or Thursday", isBest: true,
                            feedback: "Giving a muscle group roughly 48 to 72 hours before hitting it hard again lets the adaptation actually happen."),
                CoachOption(text: "Take the whole rest of the week off", isBest: false,
                            feedback: "More rest than he needs. Other muscle groups are fresh and can be trained."),
            ],
            principle: "Allow about 48 to 72 hours before training the same muscle group hard again."
        ),
        CoachQuestion(
            id: "rec-2", topic: .recovery,
            scenario: "After five hard weeks, a client's resting heart rate is up, sleep is worse, and his lifts have dropped for a week.",
            prompt: "What should you do?",
            options: [
                CoachOption(text: "Push harder to break through the plateau", isBest: false,
                            feedback: "These are fatigue signals, not laziness. More stress digs the hole deeper."),
                CoachOption(text: "Schedule an easier week with reduced volume", isBest: true,
                            feedback: "Falling performance with a raised resting heart rate and poor sleep says recovery has fallen behind. A lighter week lets him catch up."),
                CoachOption(text: "Switch every exercise to something new", isBest: false,
                            feedback: "New exercises add novelty and soreness. The problem is total fatigue, not boredom."),
            ],
            principle: "Dropping performance plus poor sleep and a raised resting heart rate calls for a lighter week."
        ),
        CoachQuestion(
            id: "rec-3", topic: .recovery,
            scenario: "A runner has a marathon in ten days and asks how to train until race day.",
            prompt: "What is the standard approach?",
            options: [
                CoachOption(text: "One last very long run to top up fitness", isBest: false,
                            feedback: "Fitness from a run that close will not arrive in time, but the fatigue will."),
                CoachOption(text: "Cut the volume, keep a little race-pace work", isBest: true,
                            feedback: "Reducing volume sheds fatigue while short efforts at pace keep the legs sharp. That is a taper."),
                CoachOption(text: "Stop all running completely until the race", isBest: false,
                            feedback: "Total rest for ten days leaves most runners feeling flat. Reduce, don't remove."),
            ],
            principle: "Taper: reduce volume, keep some intensity."
        ),
        CoachQuestion(
            id: "safe-1", topic: .safety,
            scenario: "Mid-set on a lunge, a client reports a sharp, pinpoint pain in the front of one knee.",
            prompt: "What is the right call?",
            options: [
                CoachOption(text: "Encourage him to finish the set", isBest: false,
                            feedback: "Sharp joint pain is a stop signal. Muscle burn is not the same thing."),
                CoachOption(text: "Stop, switch to a pain-free option, and refer him if it persists", isBest: true,
                            feedback: "Stop the painful movement, find a version that does not hurt, and send him to a clinician if it keeps happening. Diagnosis is not a trainer's job."),
                CoachOption(text: "Tell him exactly which ligament is injured", isBest: false,
                            feedback: "Trainers do not diagnose. Guessing can delay proper care."),
            ],
            principle: "Sharp or joint pain means stop and modify. Refer out; never diagnose."
        ),
        CoachQuestion(
            id: "safe-2", topic: .safety,
            scenario: "A client with controlled high blood pressure holds his breath and strains through every rep.",
            prompt: "What cue do you give?",
            options: [
                CoachOption(text: "Hold your breath through the whole set for stability", isBest: false,
                            feedback: "Long breath-holds under strain spike blood pressure, which is the opposite of what he needs."),
                CoachOption(text: "Breathe out through the hard part, in on the way back", isBest: true,
                            feedback: "Exhaling through the effort keeps pressure from building and is the default cue for most clients."),
                CoachOption(text: "Breathing does not matter, focus on the weight", isBest: false,
                            feedback: "It matters a great deal here. Breath-holding raises blood pressure sharply."),
            ],
            principle: "Exhale through the hardest part of the lift, especially with blood-pressure concerns."
        ),
        CoachQuestion(
            id: "safe-3", topic: .safety,
            scenario: "A new client mentions chest tightness when climbing stairs and has not seen a doctor in years.",
            prompt: "What comes first?",
            options: [
                CoachOption(text: "Start with light cardio and see how it goes", isBest: false,
                            feedback: "Chest symptoms on exertion are a red flag. Even light exercise should wait."),
                CoachOption(text: "Medical clearance before any exercise program", isBest: true,
                            feedback: "Possible heart symptoms need a physician's assessment before training begins."),
                CoachOption(text: "A maximal fitness test to find his baseline", isBest: false,
                            feedback: "A maximal test is the riskiest possible thing to do with unexplained chest symptoms."),
            ],
            principle: "Screen first. Signs of heart trouble mean medical clearance before training."
        ),
        CoachQuestion(
            id: "safe-4", topic: .safety,
            scenario: "You have ten minutes before a client's heavy squat session.",
            prompt: "What is the best warm-up?",
            options: [
                CoachOption(text: "Ten minutes of long static hamstring stretches", isBest: false,
                            feedback: "Long static holds right before heavy lifting do not prepare the movement. Save them for after."),
                CoachOption(text: "A few minutes of easy movement, then lighter squat sets building up", isBest: true,
                            feedback: "Raise body temperature first, then rehearse the actual lift with gradually heavier sets."),
                CoachOption(text: "Go straight to the working weight", isBest: false,
                            feedback: "Cold muscles and an unrehearsed pattern under heavy load is how tweaks happen."),
            ],
            principle: "Warm up general to specific: get warm, then rehearse the lift with lighter sets."
        ),
        CoachQuestion(
            id: "old-1", topic: .olderAdults,
            scenario: "A healthy 68-year-old asks whether lifting weights is safe or whether he should just walk.",
            prompt: "What is the best answer?",
            options: [
                CoachOption(text: "Just walk. Weights are risky at his age", isBest: false,
                            feedback: "Walking is good, but it does little to stop the loss of muscle and bone that comes with age."),
                CoachOption(text: "Strength training is safe and valuable when progressed sensibly", isBest: true,
                            feedback: "Properly progressed resistance training preserves muscle, bone and independence. It is one of the most useful things he can do."),
                CoachOption(text: "Only use machines and never go above very light loads", isBest: false,
                            feedback: "Too restrictive. Older adults respond well to challenging loads introduced gradually."),
            ],
            principle: "Age is a reason to strength train, not a reason to avoid it."
        ),
        CoachQuestion(
            id: "old-2", topic: .olderAdults,
            scenario: "A 70-year-old client's main fear is falling. He is already doing basic strength work.",
            prompt: "What should you add?",
            options: [
                CoachOption(text: "More seated machine work", isBest: false,
                            feedback: "Seated work removes the balance challenge, which is exactly what he needs to practise."),
                CoachOption(text: "Standing balance drills and some quicker, lighter lifts", isBest: true,
                            feedback: "Catching yourself takes balance and the ability to produce force fast. Both fade with age unless trained."),
                CoachOption(text: "Long slow stretching sessions", isBest: false,
                            feedback: "Flexibility has its place, but it does not train reacting to a stumble."),
            ],
            principle: "Fall prevention needs balance practice and fast force, not strength alone."
        ),
        CoachQuestion(
            id: "old-3", topic: .olderAdults,
            scenario: "A 60-year-old returning after ten years away wants to resume the program he ran at 35.",
            prompt: "How do you start him?",
            options: [
                CoachOption(text: "Give him the old program. He knows the lifts", isBest: false,
                            feedback: "Skill memory comes back fast; tendons and joints do not. The old loads are a recipe for a strain."),
                CoachOption(text: "Lower loads, longer warm-ups, and build over several weeks", isBest: true,
                            feedback: "Start well inside his ability and progress steadily. Connective tissue needs more time than muscle."),
                CoachOption(text: "Bodyweight only, permanently", isBest: false,
                            feedback: "Too cautious. He can and should return to loaded training, just gradually."),
            ],
            principle: "Returning lifters: start conservatively and give joints and tendons time to catch up."
        ),
        CoachQuestion(
            id: "end-1", topic: .endurance,
            scenario: "A marathon runner asks whether strength training will just make him heavy and slow.",
            prompt: "What is the accurate answer?",
            options: [
                CoachOption(text: "Yes, runners should avoid weights", isBest: false,
                            feedback: "Two short strength sessions a week do not add meaningful bulk for a runner logging miles."),
                CoachOption(text: "Done sensibly it improves running economy and resilience", isBest: true,
                            feedback: "Stronger legs waste less energy per stride and tolerate mileage better. It supports running rather than fighting it."),
                CoachOption(text: "Only very light weights for 30 reps help runners", isBest: false,
                            feedback: "Running already supplies the endurance stimulus. Runners benefit more from heavier, lower-rep work."),
            ],
            principle: "Strength work supports endurance: better economy and fewer injuries."
        ),
        CoachQuestion(
            id: "end-2", topic: .endurance,
            scenario: "A client must do a hard run and a heavy leg session on the same day. Running is his priority.",
            prompt: "How should the day be arranged?",
            options: [
                CoachOption(text: "Lift first, then run immediately after", isBest: false,
                            feedback: "The priority session ends up being done on tired legs."),
                CoachOption(text: "Run first, lift several hours later", isBest: true,
                            feedback: "Do the priority session fresh and leave a gap of hours so the second session is not wrecked."),
                CoachOption(text: "Alternate a lifting set with a sprint", isBest: false,
                            feedback: "Neither quality gets trained well, and fatigue makes both riskier."),
            ],
            principle: "Same-day sessions: priority first, with hours between them."
        ),
        CoachQuestion(
            id: "end-3", topic: .endurance,
            scenario: "A runner's long run is Saturday. He wants to know where his one heavy leg session should go.",
            prompt: "Which day is best?",
            options: [
                CoachOption(text: "Friday, the day before the long run", isBest: false,
                            feedback: "Heavy legs on Friday means a long run on sore, tired legs."),
                CoachOption(text: "Tuesday or Wednesday, well clear of the long run", isBest: true,
                            feedback: "Mid-week leaves time to recover before Saturday and after the previous long run."),
                CoachOption(text: "Sunday, the day after the long run", isBest: false,
                            feedback: "The legs need recovery after the long run, not their heaviest loading of the week."),
            ],
            principle: "Keep the heaviest leg work away from the key run of the week."
        ),
    ]
}
