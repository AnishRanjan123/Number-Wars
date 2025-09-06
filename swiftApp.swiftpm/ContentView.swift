import SwiftUI
import Combine
import AVFoundation

// MARK: - Difficulty Enum

enum Difficulty: String, CaseIterable, Identifiable {
    case Easy, Medium, Hard
    
    var id: String { self.rawValue }
    
    var color: Color {
        switch self {
        case .Easy: return Color.green
        case .Medium: return Color.orange
        case .Hard: return Color.red
        }
    }
}

// MARK: - VisualEffectBlur

struct VisualEffectBlur: UIViewRepresentable {
    var blurStyle: UIBlurEffect.Style
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: blurStyle))
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) { }
}

// MARK: - Welcome Screen

struct WelcomeView: View {
    @State private var animateTitle = false
    
    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [Color.black]),
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Text("Welcome to Ultimate Math Arena!")
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .scaleEffect(animateTitle ? 1.05 : 0.95)
                    .animation(Animation.easeInOut(duration: 2).repeatForever(autoreverses: true), value: animateTitle)
                    .onAppear { animateTitle = true }
                    .padding(.horizontal)
                
                NavigationLink(destination: DifficultySelectionView()) {
                    Text("Get Started")
                        .font(.title2)
                        .bold()
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.blue.opacity(0.8)))
                        .foregroundColor(.white)
                        .shadow(radius: 10)
                }
                .padding(.horizontal, 40)
            }
        }
    }
}

// MARK: - Difficulty & Time Selection Screen

struct DifficultySelectionView: View {
    @State private var selectedDifficulty: Difficulty? = nil
    @State private var gameTime: Double = 30
    @State private var navigateToGame = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("Choose Your Battle")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                ForEach(Difficulty.allCases) { difficulty in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedDifficulty = difficulty
                            navigateToGame = true
                        }
                    }) {
                        Text(difficulty.rawValue)
                            .font(.title2)
                            .bold()
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(difficulty.color)
                            .foregroundColor(.white)
                            .cornerRadius(15)
                            .scaleEffect(selectedDifficulty == difficulty ? 1.1 : 1.0)
                            .animation(.spring(), value: selectedDifficulty)
                    }
                    .padding(.horizontal)
                }
                VStack(spacing: 10) {
                    Text("Game Time: \(Int(gameTime)) sec")
                        .font(.title2)
                        .bold()
                        .fontWeight(.heavy)
                        .foregroundColor(.white)
                    Slider(value: $gameTime, in: 10...120, step: 1)
                        .accentColor(.blue)
                        .padding(.vertical, 10)
                }
                
                if selectedDifficulty != nil {
                    NavigationLink(
                        destination: MathChallengeGame(difficulty: selectedDifficulty!, totalTime: Int(gameTime)),
                        isActive: $navigateToGame,
                        label: { EmptyView() }
                    )
                }
                
                Spacer()
            }
            .padding()
        }
    }
}

// MARK: - Math Challenge Game Screen

struct MathChallengeGame: View {
    let difficulty: Difficulty
    let totalTime: Int
    
    @State private var score = 0
    @AppStorage var highScore: Int
    @State private var previousHighScore: Int = 0
    @State private var timeRemaining: Int
    @State private var isGameActive = false
    @State private var currentProblem = ""
    @State private var userAnswer = ""
    @State private var isCorrect: Bool? = nil
    @State private var correctAnswer: Int = 0
    @State private var timer: AnyCancellable? = nil
    @State private var showSparkle = false
    @State private var showGoodLuckPopup = false
    @State private var showNewHighScorePopup = false
    @State private var showGameOverPopup: Bool = false
    @State private var pulse = false
    @State private var resultMessage: String = ""
    
    let timerInterval = 1.0
    let operations = ["+", "-", "×", "÷"]
    
    init(difficulty: Difficulty, totalTime: Int) {
        self.difficulty = difficulty
        self.totalTime = totalTime
        _timeRemaining = State(initialValue: totalTime)
        _highScore = AppStorage(wrappedValue: 0, "HighScore_\(totalTime)")
    }
    
    // Control button only shows "Start Game" when inactive and "Reset Game" when active.
    var controlButtonTitle: String {
        if isGameActive {
            return "Reset Game"
        } else {
            return "Start Game"
        }
    }
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(gradient: Gradient(colors: [Color.black]),
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("⚔️ Number Wars ⚔️")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 2)
                    .padding(.top, 30)
                
                HStack {
                    FancyScoreView(score: score, highScore: highScore)
                    Spacer()
                    FancyTimerView(timeRemaining: timeRemaining, totalTime: totalTime, pulse: $pulse)
                }
                .padding(.horizontal)
                .padding(.top, 50)
                
                FancyProblemCard(problem: currentProblem, isCorrect: isCorrect)
                    .padding(.horizontal)
                    .frame(height: 220)
                    .transition(.scale.combined(with: .opacity))
         
                Text("Your Answer:")
                    .foregroundColor(.white)
                    .font(.title3)
                    .bold()
                TextField("", text: $userAnswer)
                    .keyboardType(.numberPad)
                    .font(.title2)
                    .padding()
                    .foregroundColor(.white)
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.gray).opacity(0.3))
                    .padding(.horizontal)
                
                // Control Buttons
                HStack(spacing: 20) {
                    GradientButton(
                        label: "Submit",
                        disabled: !isGameActive || userAnswer.isEmpty,
                        colors: [Color.blue],
                        action: checkAnswer
                    )
                    GradientButton(
                        label: controlButtonTitle,
                        disabled: showGameOverPopup, // Disable when game over popup is visible
                        colors: isGameActive ? [Color.red] : [Color.green],
                        action: {
                            if isGameActive {
                                resetGame()
                            } else {
                                startGame()
                            }
                        }
                    )
                }
                .padding(.horizontal)
                .padding(.bottom, 50)
            }
            .padding()
            
            // Good Luck Popup
            if showGoodLuckPopup {
                GoodLuckPopupView()
                    .transition(.scale)
                    .zIndex(1)
                    .ignoresSafeArea()
            }
            
            // New High Score Popup Overlay
            if showNewHighScorePopup {
                NewHighScorePopupView(newHighScore: score)
                    .transition(.scale)
                    .zIndex(2)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                            withAnimation { showNewHighScorePopup = false }
                        }
                    }
            }
            
            // Game Over Popup Overlay
            if showGameOverPopup {
                GameOverPopupView(score: score, playAgain: {
                    withAnimation {
                        // Stop error sound if still playing before resetting
                        audioPlayer?.stop()
                        resetGame()
                        showGameOverPopup = false
                    }
                })
                .transition(.scale)
                .zIndex(3)
            }
        }
        .overlay(
            Group {
                if !resultMessage.isEmpty {
                    VStack {
                        Spacer()
                        Text(resultMessage)
                            .font(.title3)
                            .foregroundColor(.red)
                            .padding()
                            .background(Color.black.opacity(0.7))
                            .cornerRadius(8)
                    }
                    .padding(.bottom, 100)
                    .transition(.opacity)
                }
            }
        )
        .onAppear { generateProblem() }
    }
    
    // MARK: - Game Logic Functions
    
    func generateProblem() {
        let (problem, answer) = generateMathProblem()
        withAnimation(.easeInOut) {
            currentProblem = problem
            correctAnswer = answer
        }
    }
    
    func generateMathProblem() -> (String, Int) {
        let r = Double.random(in: 0...1)
        switch difficulty {
        case .Easy:
            if r < 0.8 {
                return generateSimpleProblem(range: 5...20)
            } else {
                return generateOneBracketProblem(range: 5...20)
            }
        case .Medium:
            if r < 0.5 {
                return generateSimpleProblem(range: 10...50)
            } else {
                return generateOneBracketProblem(range: 10...50)
            }
        case .Hard:
            if r < 0.3 {
                return generateSimpleProblem(range: 50...100)
            } else if r < 0.8 {
                return generateOneBracketProblem(range: 50...100)
            } else {
                return generateTwoBracketProblem(range: 50...100)
            }
        }
    }
    
    func generateSimpleProblem(range: ClosedRange<Int>) -> (String, Int) {
        let op = operations.randomElement()!
        let a = Int.random(in: range)
        let b = Int.random(in: range)
        switch op {
        case "+":
            return ("\(a) + \(b) = ?", a + b)
        case "-":
            return ("\(a) - \(b) = ?", a - b)
        case "×":
            return ("\(a) × \(b) = ?", a * b)
        case "÷":
            let divisor = Int.random(in: 2...range.upperBound)
            let factor = Int.random(in: range)
            return ("\(factor * divisor) ÷ \(divisor) = ?", factor)
        default:
            return ("\(a) + \(b) = ?", a + b)
        }
    }
    
    func generateOneBracketProblem(range: ClosedRange<Int>) -> (String, Int) {
        let op1 = operations.randomElement()!
        let op2 = operations.randomElement()!
        let a = Int.random(in: range)
        let b = Int.random(in: range)
        let c = Int.random(in: range)
        var result1 = 0
        var bracketString = ""
        switch op1 {
        case "+":
            result1 = a + b
            bracketString = "(\(a) + \(b))"
        case "-":
            result1 = a - b
            bracketString = "(\(a) - \(b))"
        case "×":
            result1 = a * b
            bracketString = "(\(a) × \(b))"
        case "÷":
            let divisor = Int.random(in: 2...range.upperBound)
            let factor = a
            result1 = factor
            bracketString = "(\(factor * divisor) ÷ \(divisor))"
        default:
            result1 = a + b
            bracketString = "(\(a) + \(b))"
        }
        var finalResult = 0
        var problemString = ""
        switch op2 {
        case "+":
            finalResult = result1 + c
            problemString = "\(bracketString) + \(c) = ?"
        case "-":
            finalResult = result1 - c
            problemString = "\(bracketString) - \(c) = ?"
        case "×":
            finalResult = result1 * c
            problemString = "\(bracketString) × \(c) = ?"
        case "÷":
            let divisor = Int.random(in: 2...range.upperBound)
            finalResult = result1 / divisor
            problemString = "\(bracketString) ÷ \(divisor) = ?"
        default:
            finalResult = result1 + c
            problemString = "\(bracketString) + \(c) = ?"
        }
        return (problemString, finalResult)
    }
    
    func generateTwoBracketProblem(range: ClosedRange<Int>) -> (String, Int) {
        let op1 = operations.randomElement()!
        let op2 = operations.randomElement()!
        let op3 = operations.randomElement()!
        let a = Int.random(in: range)
        let b = Int.random(in: range)
        let c = Int.random(in: range)
        let d = Int.random(in: range)
        var result1 = 0, result2 = 0
        var bracket1 = ""
        var bracket2 = ""
        switch op1 {
        case "+":
            result1 = a + b
            bracket1 = "(\(a) + \(b))"
        case "-":
            result1 = a - b
            bracket1 = "(\(a) - \(b))"
        case "×":
            result1 = a * b
            bracket1 = "(\(a) × \(b))"
        case "÷":
            let divisor = Int.random(in: 2...range.upperBound)
            let factor = a
            result1 = factor
            bracket1 = "(\(factor * divisor) ÷ \(divisor))"
        default:
            result1 = a + b
            bracket1 = "(\(a) + \(b))"
        }
        switch op3 {
        case "+":
            result2 = c + d
            bracket2 = "(\(c) + \(d))"
        case "-":
            result2 = c - d
            bracket2 = "(\(c) - \(d))"
        case "×":
            result2 = c * d
            bracket2 = "(\(c) × \(d))"
        case "÷":
            let divisor = Int.random(in: 2...range.upperBound)
            let factor = c
            result2 = factor
            bracket2 = "(\(factor * divisor) ÷ \(divisor))"
        default:
            result2 = c + d
            bracket2 = "(\(c) + \(d))"
        }
        var finalResult = 0
        var problemString = ""
        switch op2 {
        case "+":
            finalResult = result1 + result2
            problemString = "\(bracket1) + \(bracket2) = ?"
        case "-":
            finalResult = result1 - result2
            problemString = "\(bracket1) - \(bracket2) = ?"
        case "×":
            finalResult = result1 * result2
            problemString = "\(bracket1) × \(bracket2) = ?"
        case "÷":
            let adjusted = result2 == 0 ? 1 : result2
            finalResult = result1 / adjusted
            problemString = "\(bracket1) ÷ \(bracket2) = ?"
        default:
            finalResult = result1 + result2
            problemString = "\(bracket1) + \(bracket2) = ?"
        }
        return (problemString, finalResult)
    }
    
    func checkAnswer() {
        guard let userInt = Int(userAnswer) else { return }
        if userInt == correctAnswer {
            withAnimation(.spring()) {
                score += 1
                if score > previousHighScore {
                    highScore = score
                    previousHighScore = score
                    showNewHighScorePopup = true
                }
                isCorrect = true
                showSparkle = true
                resultMessage = ""
                playSound(sound: "correct", type: "mp3")
                hapticFeedback(type: .success)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                withAnimation {
                    showSparkle = false
                    userAnswer = ""
                    isCorrect = nil
                    generateProblem()
                }
            }
        } else {
            withAnimation(.spring()) {
                isCorrect = false
                resultMessage = "Try again ❌"
                playSound(sound: "error-126627", type: "mp3")
                hapticFeedback(type: .error)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                withAnimation {
                    resultMessage = ""
                }
            }
        }
    }
    
    func startGame() {
        isGameActive = true
        score = 0
        previousHighScore = highScore
        timeRemaining = totalTime
        userAnswer = ""
        isCorrect = nil
        resultMessage = ""
        generateProblem()
        withAnimation { showGoodLuckPopup = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { showGoodLuckPopup = false }
            pulse = true
            timer = Timer.publish(every: timerInterval, on: .main, in: .common)
                .autoconnect()
                .sink { _ in
                    if timeRemaining > 0 {
                        timeRemaining -= 1
                    } else {
                        endGame()
                    }
                }
        }
    }
    
    func endGame() {
        isGameActive = false
        timer?.cancel()
       
        pulse = false
        showGameOverPopup = true
    }
    
    func resetGame() {
        endGame()
        score = 0
        timeRemaining = totalTime
        userAnswer = ""
        isCorrect = nil
        resultMessage = ""
        generateProblem()
    }
    
    // MARK: - Helper Functions
    
    @State private var audioPlayer: AVAudioPlayer?
    
    func playSound(sound: String, type: String) {
        if let path = Bundle.main.path(forResource: sound, ofType: type) {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
                audioPlayer?.play()
            } catch {
                print("Error playing sound: \(error)")
            }
        }
    }
    
    func hapticFeedback(type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }
}

// MARK: - Game Over Popup View

struct GameOverPopupView: View {
    let score: Int
    let playAgain: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Game Over!")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(.white)
            Text("Your score: \(score)")
                .font(.title2)
                .foregroundColor(.white)
            Button(action: playAgain) {
                Text("Play Again")
                    .font(.title3.bold())
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .cornerRadius(10)
                    .foregroundColor(.white)
            }
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(LinearGradient(gradient: Gradient(colors: [Color.red, Color.purple]),
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .shadow(color: Color.black.opacity(0.3), radius: 10, x: 0, y: 5)
        )
        .padding()
    }
}

// MARK: - Custom Subviews

struct ScoreView: View {
    let score: Int
    let highScore: Int
    var body: some View {
        HStack {
            Text("Score: \(score)")
            Text("High: \(highScore)")
        }
        .font(.title2)
        .bold()
        .padding(10)
        .background(Color.white.opacity(0.3))
        .cornerRadius(12)
        .foregroundColor(.white)
    }
}

struct ProgressBarView: View {
    let timeRemaining: Int
    let totalTime: Int

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle()
                    .frame(height: 10)
                    .opacity(0.3)
                    .foregroundColor(.white)
                Rectangle()
                    .frame(width: CGFloat(timeRemaining) / CGFloat(totalTime) * geometry.size.width, height: 10)
                    .foregroundColor(timeRemaining > totalTime / 2 ? .green : .red)
                    .animation(.linear, value: timeRemaining)
            }
            .cornerRadius(5)
        }
        .frame(height: 10)
    }
}

struct ProblemCardView: View {
    let problem: String
    let isCorrect: Bool?
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.1))
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(LinearGradient(
                            gradient: Gradient(colors: [.white.opacity(0.3), .clear]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
            Text(problem)
                .font(.system(size: 42, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .padding()
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(isCorrect == nil ? Color.clear : (isCorrect! ? Color.green : Color.red), lineWidth: 4)
        )
        .padding(.vertical, 10)
    }
}

struct FancyScoreView: View {
    let score: Int
    let highScore: Int
    var body: some View {
        Group {
            HStack(spacing: 20) {
                // Score Badge
                VStack(spacing: 5) {
                    Text("Score")
                        .font(.title3)
                        .bold()
                        .foregroundColor(.white)
                    Text("\(score)")
                        .font(.title)
                        .bold()
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 20)
                        .background(Capsule().fill(Color.blue.opacity(0.8)))
                        .shadow(radius: 4)
                }
                // High Score Card with Trophy
                VStack(spacing: 5) {
                    Text("High Score")
                        .font(.title3)
                        .bold()
                        .foregroundColor(.white)
                        .fixedSize()
                    VStack {
                        Image(systemName: "trophy.fill")
                            .foregroundColor(.yellow)
                            .font(.largeTitle)
                        Text("\(highScore)")
                            .font(.title)
                            .bold()
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.9)))
                    .shadow(radius: 5)
                }
            }
        }
        .transaction { transaction in
            transaction.animation = nil
        }
    }
}

struct FancyTimerView: View {
    let timeRemaining: Int
    let totalTime: Int
    @Binding var pulse: Bool
    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: CGFloat(timeRemaining) / CGFloat(totalTime))
                .stroke(
                    AngularGradient(gradient: Gradient(colors: [.green, .yellow, .red]), center: .center),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 140, height: 140)
                .animation(.linear, value: timeRemaining)
            VStack(spacing: 4) {
                Text("\(timeRemaining)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(radius: 5)
                Text("sec")
                    .font(.title3)
                    .bold()
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }
}

struct FancyProblemCard: View {
    let problem: String
    let isCorrect: Bool?
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.1))
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(LinearGradient(
                            gradient: Gradient(colors: [.white.opacity(0.3), .clear]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
            Text(problem)
                .font(.system(size: 42, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .padding()
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(isCorrect == nil ? Color.clear : (isCorrect! ? Color.green : Color.red), lineWidth: 4)
        )
        .padding(.vertical, 10)
    }
}

struct GradientButton: View {
    let label: String
    let disabled: Bool
    let colors: [Color]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.title3.bold())
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(gradient: Gradient(colors: colors),
                                   startPoint: .leading,
                                   endPoint: .trailing)
                )
                .cornerRadius(15)
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.4), radius: 5, x: 0, y: 3)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.5 : 1)
    }
}

struct GoodLuckPopupView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hand.thumbsup.fill")
                .font(.system(size: 50))
                .foregroundColor(.yellow)
                .shadow(radius: 5)
            Text("Good luck mates!")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(LinearGradient(gradient: Gradient(colors: [Color.pink, Color.purple]),
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .shadow(color: Color.purple.opacity(0.6), radius: 10, x: 0, y: 5)
        )
        .padding()
        .background(Color.black.opacity(0.4))
    }
}

struct NewHighScorePopupView: View {
    let newHighScore: Int
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "star.fill")
                .font(.system(size: 50))
                .foregroundColor(.yellow)
                .shadow(radius: 5)
            Text("New High Score!")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("You set a new record of \(newHighScore)!")
                .font(.title2)
                .foregroundColor(.white)
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(LinearGradient(gradient: Gradient(colors: [Color.blue, Color.purple]),
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .shadow(color: Color.purple.opacity(0.6), radius: 10, x: 0, y: 5)
        )
        .padding()
        .background(Color.black.opacity(0.4))
    }
}

// MARK: - ContentView & App

struct ContentView: View {
    var body: some View {
        NavigationView {
            WelcomeView()
        }
    }
}


struct MathChallengeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
