import Foundation

/// Seed data transcribed verbatim from the mockup's `workoutPlan` (see
/// mockup/index.html + the JSON dump). Only the Chest & Triceps day was ever
/// fully built; the other days exist as label-only tiles and must be authored
/// later (or generated via the Claude proxy between cycles). We do NOT invent
/// exercises for them. (CLAUDE.md §3.3.)
enum WorkoutSeed {

    struct SeedExercise {
        let muscleGroup: String
        let name: String
        let targetWeight: Double
        let sets: Int
        let targetReps: Int        // leading number of repRange ("45s" -> 45)
        let repDisplay: String     // exactly as shown, e.g. "8", "45s", "BW"
        let sourceUrl: String
        let sourceSite: String
        let formCue: String
        let isFinisher: Bool
    }

    struct SeedDay {
        let dayLabel: String
        let splitFocus: String
        let weekday: Int           // Calendar weekday (Sun = 1)
        let weekNumber: Int
        let totalWeeks: Int
        let exercises: [SeedExercise]   // empty == label-only tile
        let isRest: Bool
    }

    // Cycle metadata (Hypertrophy / Build, Week 3 of 7).
    static let cycleProgram = TrainingProgram.hypertrophy
    static let cycleWeek = 3
    static let cycleTotalWeeks = 7

    /// The single fully-built day.
    static let chestTriceps = SeedDay(
        dayLabel: "Chest & Triceps",
        splitFocus: "Push",
        weekday: 3,               // Tuesday
        weekNumber: 3,
        totalWeeks: 7,
        exercises: [
            ex("Chest", "Flat DB Press", 35, 4, 8, "8",
               "https://exrx.net/WeightExercises/PectoralSternal/DBBenchPress", "ExRx.net",
               "Lie flat on the bench, press dumbbells up until arms are extended, lower under control to chest level."),
            ex("Chest", "DB Fly", 20, 4, 12, "12",
               "https://exrx.net/WeightExercises/PectoralSternal/DBFly", "ExRx.net",
               "Lie flat with a slight elbow bend, lower dumbbells out to the sides in an arc, squeeze chest to bring them back together."),
            ex("Chest", "DB Pullover", 25, 4, 12, "12",
               "https://exrx.net/WeightExercises/PectoralSternal/DBPullover", "ExRx.net",
               "Lie across the bench holding one dumbbell overhead with both hands, lower it behind your head in an arc, pull back to start."),
            ex("Chest", "DB Squeeze Press", 15, 4, 12, "12",
               "https://weighttraining.guide/exercises/dumbbell-squeeze-bench-press/", "Weight Training Guide",
               "Press two dumbbells together at chest level, squeeze them into each other as you press up and lower."),
            ex("Triceps", "Overhead Triceps Ext.", 15, 4, 12, "12",
               "https://exrx.net/WeightExercises/Triceps/DBTriExt", "ExRx.net",
               "Hold one dumbbell overhead with both hands, lower it behind your head bending only at the elbows, extend back up."),
            ex("Triceps", "Triceps Kickback", 12, 4, 15, "15",
               "https://exrx.net/WeightExercises/Triceps/DBKickback", "ExRx.net",
               "Hinge forward, upper arm parallel to the floor, extend the forearm straight back, squeeze the triceps at the top."),
            ex("Triceps", "Close-Grip Floor Press", 25, 4, 12, "12",
               "https://www.muscleandstrength.com/exercises/dumbbell-floor-press.html", "Muscle & Strength",
               "Lying on the floor, press dumbbells straight up with elbows tucked close to the body, lower until upper arms touch the floor."),
            ex("Triceps", "Tate Press", 15, 4, 12, "12",
               "https://www.muscleandstrength.com/exercises/dumbbell-tate-press", "Muscle & Strength",
               "Lying flat, hold dumbbells over your chest with elbows pointed out, lower the weights toward your chest by bending the elbows, press back up."),
            // Ab Finisher — rotates daily in the real app; this is one day's set.
            fin("Abs", "Lying Leg Raise", 0, 15, "15",
                "https://www.muscleandstrength.com/exercises/lying-floor-leg-raise.html", "Muscle & Strength",
                "Lie flat, legs straight, raise them to vertical using your lower abs, lower under control without touching the floor."),
            fin("Abs", "DB Russian Twist", 10, 20, "20",
                "https://www.muscleandstrength.com/exercises/russian-twist.html", "Muscle & Strength",
                "Sit with knees bent, lean back slightly, rotate the dumbbell side to side while keeping your core engaged."),
            fin("Abs", "Plank", 0, 45, "45s",
                "https://www.muscleandstrength.com/exercises/hover.html", "Muscle & Strength",
                "Forearms and toes on the floor, body in a straight line from head to heels, brace your core and hold."),
            fin("Abs", "DB Side Bend", 15, 15, "15",
                "https://www.muscleandstrength.com/exercises/seated-dumbbell-side-bends.html", "Muscle & Strength",
                "Stand holding one dumbbell at your side, bend directly sideways at the waist, return to upright without twisting."),
        ],
        isRest: false
    )

    /// Label-only tiles for the rest of the split week (no exercises authored).
    static let upcomingDays: [SeedDay] = [
        labelDay("Back & Shoulders", "Pull", 4),
        labelDay("Shoulders & Biceps", "Pull", 5),
        SeedDay(dayLabel: "Rest", splitFocus: "Rest", weekday: 6, weekNumber: 3, totalWeeks: 7, exercises: [], isRest: true),
        labelDay("Legs", "Legs", 7),
    ]

    // MARK: builders

    private static func ex(_ mg: String, _ name: String, _ w: Double, _ sets: Int, _ reps: Int,
                           _ display: String, _ url: String, _ site: String, _ cue: String) -> SeedExercise {
        SeedExercise(muscleGroup: mg, name: name, targetWeight: w, sets: sets, targetReps: reps,
                     repDisplay: display, sourceUrl: url, sourceSite: site, formCue: cue, isFinisher: false)
    }
    private static func fin(_ mg: String, _ name: String, _ w: Double, _ reps: Int,
                            _ display: String, _ url: String, _ site: String, _ cue: String) -> SeedExercise {
        SeedExercise(muscleGroup: mg, name: name, targetWeight: w, sets: 1, targetReps: reps,
                     repDisplay: display, sourceUrl: url, sourceSite: site, formCue: cue, isFinisher: true)
    }
    private static func labelDay(_ label: String, _ focus: String, _ weekday: Int) -> SeedDay {
        SeedDay(dayLabel: label, splitFocus: focus, weekday: weekday, weekNumber: 3, totalWeeks: 7, exercises: [], isRest: false)
    }
}
