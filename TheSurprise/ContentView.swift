//
//  ContentView.swift
//  TheSurprise
//
//  Created by Preet Patel on 6/23/25.
//

import SwiftUI

struct ContentView: View {
    @Binding var lockTrigger: Int
    @State private var isUnlocked = false
    @State private var password = ""
    @State private var showConfetti = false
    @State private var selectedTab = 0
    @State private var showFake = false // NEW: Track if fake view should be shown
    
    // Add this initializer for previews and default usage
    init(lockTrigger: Binding<Int> = .constant(0)) {
        self._lockTrigger = lockTrigger
    }
    
    var body: some View {
        Group {
            if isUnlocked {
                MainAnniversaryView(
                    showConfetti: $showConfetti, 
                    selectedTab: $selectedTab,
                    lockApp: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isUnlocked = false
                            password = ""
                        }
                    }
                )
            } else if showFake {
                FakeAnniversaryView(lockApp: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showFake = false
                        password = ""
                    }
                })
            } else {
                PasswordLockView(password: $password, isUnlocked: $isUnlocked, showConfetti: $showConfetti, showFake: $showFake)
            }
        }
        .onChange(of: lockTrigger) { _ in
            withAnimation(.easeInOut(duration: 0.3)) {
                isUnlocked = false
                showFake = false
                password = ""
            }
        }
    }
}

struct PasswordLockView: View {
    @Binding var password: String
    @Binding var isUnlocked: Bool
    @Binding var showConfetti: Bool
    @Binding var showFake: Bool // NEW: Bind to ContentView
    @State private var input: String = ""
    @State private var lastResult: String = ""
    
    let correctCode = "72.21"
    let fakeCode = "1227" // NEW: Fake code
    let buttons: [[String]] = [
        ["⌫", "AC", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        ["±", "0", ".", "="]
    ]
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                // Calculator display
                ZStack(alignment: .trailing) {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(.systemGray6))
                        .frame(width: 320, height: 80)
                        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                    Text(input.isEmpty ? (lastResult.isEmpty ? "0" : lastResult) : input)
                        .font(.system(size: 48, weight: .medium, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 20)
                        .frame(width: 320, alignment: .trailing)
                        .lineLimit(1)
                        .truncationMode(.head)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 12) {
                    ForEach(0..<buttons.count, id: \.self) { row in
                        HStack(spacing: 12) {
                            ForEach(0..<buttons[row].count, id: \.self) { col in
                                let label = buttons[row][col]
                                Button(action: {
                                    handleButton(label)
                                }) {
                                    ZStack {
                                        Circle()
                                            .fill(buttonColor(label))
                                            .frame(width: 80, height: 80)
                                            .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
                                        Text(label)
                                            .font(.system(size: 28, weight: .medium))
                                            .foregroundColor(textColor(label))
                                    }
                                }
                                .buttonStyle(ScaleButtonStyle())
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer(minLength: 50)
                Text("Built Start Date 06/23/25")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.5))
                Text("Preet Patel")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(.vertical)
        }
    }
    
    private func buttonColor(_ label: String) -> Color {
        if ["÷", "×", "-", "+", "="] .contains(label) { return Color.orange }
        if ["AC", "⌫", "±", "%"] .contains(label) { return Color(.systemGray3) }
        return Color(.systemGray2)
    }
    
    private func textColor(_ label: String) -> Color {
        if ["÷", "×", "-", "+", "="] .contains(label) { return .white }
        return .black
    }
    
    private func handleButton(_ label: String) {
        switch label {
        case "AC":
            input = ""
            lastResult = ""
        case "⌫":
            if !input.isEmpty {
                input.removeLast()
            }
        case "=":
            if input == correctCode {
                withAnimation(.easeInOut(duration: 0.5)) {
                    isUnlocked = true
                    showConfetti = true
                }
                password = input
                input = ""
                lastResult = ""
            } else if input == fakeCode {
                withAnimation(.easeInOut(duration: 0.5)) {
                    showFake = true
                }
                password = input
                input = ""
                lastResult = ""
            } else {
                let result = evaluate(input)
                lastResult = result
                input = ""
            }
        case "+", "-", "×", "÷":
            if let last = input.last, "+-×÷".contains(last) {
                // Replace last operator
                input.removeLast()
            }
            // Allow chaining: if input is empty but we have a lastResult, start from it
            if input.isEmpty, !lastResult.isEmpty {
                input = lastResult
            }
            if !input.isEmpty {
                input.append(label)
            }
        case ".":
            // Only allow one decimal per number
            let parts = input.split(whereSeparator: { "+-×÷".contains($0) })
            if let last = parts.last, !last.contains(".") {
                input.append(label)
            }
        case "±":
            if !input.isEmpty {
                if input.hasPrefix("-") {
                    input.removeFirst()
                } else {
                    input = "-" + input
                }
            }
        case "%":
            if !input.isEmpty {
                if let value = Double(input) {
                    input = String(value / 100)
                }
            }
        default:
            if input.count < 16 {
                // If there is a stale result and no pending operator, start fresh
                if input.isEmpty, !lastResult.isEmpty {
                    lastResult = ""
                }
                input.append(label)
            }
        }
    }
    
    private func evaluate(_ expression: String) -> String {
        // Only support two-operand expressions (e.g., 7+2, 8×3, 9÷3, 5-1)
        var op: Character?
        for c in expression {
            if "+-×÷".contains(c) {
                op = c
                break
            }
        }
        guard let oper = op else { return expression }
        let parts = expression.split(separator: oper, maxSplits: 1, omittingEmptySubsequences: false)
        if parts.count != 2 { return expression }
        let lhs = Double(parts[0].trimmingCharacters(in: .whitespaces)) ?? 0
        let rhs = Double(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
        var result: Double = 0
        switch oper {
        case "+": result = lhs + rhs
        case "-": result = lhs - rhs
        case "×": result = lhs * rhs
        case "÷": result = rhs == 0 ? 0 : lhs / rhs
        default: break
        }
        if result.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(result))
        } else {
            return String(result)
        }
    }
}

struct MainAnniversaryView: View {
    @Binding var showConfetti: Bool
    @Binding var selectedTab: Int
    let lockApp: () -> Void
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [Color.pink.opacity(0.2), Color.purple.opacity(0.2), Color.blue.opacity(0.1)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Animated title
                VStack(spacing: 0) {
                    Text("Happy Six Months,")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.pink, .purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: .pink.opacity(0.3), radius: 10, x: 0, y: 5)
                        .scaleEffect(1.0)
                        .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: UUID())
                        .multilineTextAlignment(.center)
                    Text("Anisha!")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.pink, .purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: .pink.opacity(0.3), radius: 10, x: 0, y: 5)
                        .scaleEffect(1.0)
                        .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: UUID())
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 60)
                .padding(.bottom, 40)
                
                // Main buttons - resized to fit 5 buttons on one page
                VStack(spacing: 15) {
                    NavigationButton(
                        title: "💌 The Letter",
                        subtitle: "A letter from Someone",
                        color: .pink,
                        action: { selectedTab = 1 }
                    )
                    
                    NavigationButton(
                        title: "📸 The Album",
                        subtitle: "Our precious memories",
                        color: .purple,
                        action: { selectedTab = 2 }
                    )
                    
                    NavigationButton(
                        title: "🎫 The Coupon",
                        subtitle: "",
                        color: .blue,
                        action: { selectedTab = 3 }
                    )
                    
                    NavigationButton(
                        title: "❓ Bonus Question",
                        subtitle: "Test your memory",
                        color: .orange,
                        action: { selectedTab = 4 }
                    )
                    
                    NavigationButton(
                        title: "💎 The Gift",
                        subtitle: "A treasure awaits",
                        color: .mint,
                        action: { selectedTab = 6 }
                    )
                }
                .padding(.horizontal, 30)
                
                Spacer()
                
                // Lock button at bottom
                Button(action: lockApp) {
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .frame(width: 50, height: 50)
                        .background(
                            Circle()
                                .fill(Color.black.opacity(0.3))
                                .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                        )
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(.bottom, 30)
            }
            
            // App Info button in bottom-right corner
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: { selectedTab = 5 }) {
                        VStack(spacing: 4) {
                            Text("ℹ️")
                                .font(.title3)
                            Text("Info")
                                .font(.caption2)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.black)
                        .frame(width: 60, height: 60)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.9))
                                .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                        )
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.trailing, 20)
                    .padding(.bottom, 30)
                }
            }
            
            // Confetti overlay
            if showConfetti {
                ConfettiView()
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
                    .onAppear {
                        print("Confetti appeared!") // Debug print
                        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                            withAnimation(.easeOut(duration: 0.5)) {
                                showConfetti = false
                            }
                        }
                    }
            }
        }
        .sheet(isPresented: Binding(
            get: { selectedTab > 0 },
            set: { if !$0 { selectedTab = 0 } }
        )) {
            switch selectedTab {
            case 1:
                LetterView()
            case 2:
                AlbumView()
            case 3:
                CouponView()
            case 4:
                BonusQuestionView()
            case 5:
                AppInfoView()
            case 6:
                NewSectionView()
            default:
                EmptyView()
            }
        }
    }
}

struct NavigationButton: View {
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Text(title)
                    .font(.title)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.9))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 85)
            .background(
                RoundedRectangle(cornerRadius: 25)
                    .fill(
                        LinearGradient(
                            colors: [color, color.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: color.opacity(0.4), radius: 15, x: 0, y: 8)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct ConfettiView: View {
    @State private var particles: [ConfettiParticle] = []
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .position(
                        x: particle.startX,
                        y: isAnimating ? particle.endY : particle.startY
                    )
                    .opacity(particle.opacity)
                    .animation(
                        .easeIn(duration: particle.duration)
                        .delay(particle.delay),
                        value: isAnimating
                    )
            }
        }
        .onAppear {
            print("ConfettiView onAppear called") // Debug print
            createParticles()
            startAnimation()
        }
    }
    
    private func createParticles() {
        let screenWidth = UIScreen.main.bounds.width
        let screenHeight = UIScreen.main.bounds.height
        
        particles = (0..<100).map { _ in
            let startX = CGFloat.random(in: 0...screenWidth)
            let startY = -50
            let endY = screenHeight + 50
            
            return ConfettiParticle(
                startX: startX,
                startY: CGFloat(startY),
                endX: startX + CGFloat.random(in: -150...150), // More horizontal spread
                endY: endY,
                color: [.pink, .purple, .blue, .yellow, .orange, .red, .green, .cyan, .mint].randomElement()!,
                size: CGFloat.random(in: 8...20),
                opacity: Double.random(in: 0.7...1.0),
                duration: Double.random(in: 2.0...4.0), // Random duration for each particle
                delay: Double.random(in: 0...1.5) // Random delay for each particle
            )
        }
    }
    
    private func startAnimation() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { // Testing with shorter delay
            isAnimating = true
        }
    }
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let startX: CGFloat
    let startY: CGFloat
    let endX: CGFloat
    let endY: CGFloat
    let color: Color
    let size: CGFloat
    let opacity: Double
    let duration: Double
    let delay: Double
}

struct LetterView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(" Anisha,")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.pink)
                    
                    Text("""
                    I’m not going to lie, I don’t really know how to write cards or letters, but I’ll give it my best shot..
                    It’s been six whole months (okay, maybe sixxx… sevennn) and honestly, it feels like we just met yesterday. These six months are only the beginning, and they’ve already been so special. You’ve been amazing and I’ve loved every bit of this time with you.
                    Sorry for being annoying sometimes, but hey, that’s what you signed up for. I can’t wait to see what the future has in store for us.

                    Love,
                    Preet
                    """)
                    .font(.title3)
                    .lineSpacing(10)
                    .foregroundColor(.primary)
                    
                    Spacer()
                    
                    HStack {
                        Spacer()
                        Text("CODE: L")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 15)
                                    .fill(Color.white)
                                    .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                            )
                        Spacer()
                    }
                }
                .padding()
            }
            .navigationTitle("💌 The Letter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct AlbumView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedImageIndex: Int? = nil
    @State private var showImagePreview = false
    
    var body: some View {
        NavigationView {
            GeometryReader { geometry in
                let screenWidth = geometry.size.width
                let screenHeight = geometry.size.height
                let imageSize = min(screenWidth / 3, screenHeight / 5)
                
                VStack(spacing: 0) {
                    ForEach(0..<5) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<3) { col in
                                let index = row * 3 + col
                                Button(action: {
                                    print("Tapped image at index: \(index)")
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        selectedImageIndex = index
                                        showImagePreview = true
                                    }
                                }) {
                                    RoundedRectangle(cornerRadius: 0)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    row == 0 ? .pink.opacity(0.4) : row == 1 ? .purple.opacity(0.4) : row == 2 ? .blue.opacity(0.4) : row == 3 ? .mint.opacity(0.4) : .orange.opacity(0.4),
                                                    row == 0 ? .purple.opacity(0.4) : row == 1 ? .blue.opacity(0.4) : row == 2 ? .mint.opacity(0.4) : row == 3 ? .orange.opacity(0.4) : .pink.opacity(0.4)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: imageSize, height: imageSize)
                                        .overlay(
                                            Image("photo\(index + 1)")
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: imageSize * 0.96, height: imageSize * 0.96)
                                                .clipped()
                                                .cornerRadius(12)
                                        )
                                }
                                .buttonStyle(ScaleButtonStyle())
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Code at bottom
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text("CODE: O")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 15)
                                    .fill(Color.white)
                                    .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                            )
                        Spacer()
                    }
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("📸 Our Album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showImagePreview) {
                if let selectedIndex = selectedImageIndex {
                    ImagePreviewView(
                        imageName: "photo\(selectedIndex + 1)",
                        imageIndex: selectedIndex,
                        totalImages: 15,
                        dismiss: {
                            showImagePreview = false
                            selectedImageIndex = nil
                        }
                    )
                    .onAppear {
                        print("ImagePreviewView appeared for index: \(selectedIndex)")
                    }
                }
            }
        }
    }
}

struct BonusQuestionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentQuestion = 1
    @State private var selectedMonth = ""
    @State private var selectedDay = ""
    @State private var showError = false
    
    let months = ["January", "February", "March", "April", "May", "June", 
                  "July", "August", "September", "October", "November", "December"]
    let daysOfWeek = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.orange.opacity(0.1), Color.pink.opacity(0.1)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    if currentQuestion == 1 {
                        // Month question
                        VStack(spacing: 25) {
                            Text("❓ Bonus Question")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            
                            Text("What month did we first exchange words?")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.black.opacity(0.3))
                                )
                            
                            Text("(Day before Niche Pizza)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                                .italic()
                                .padding(.horizontal)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.black.opacity(0.2))
                                )
                            
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 15) {
                                ForEach(months, id: \.self) { month in
                                    Button(action: {
                                        selectedMonth = month
                                        if month == "October" {
                                            withAnimation(.easeInOut(duration: 0.5)) {
                                                currentQuestion = 2
                                            }
                                        } else {
                                            showError = true
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                                showError = false
                                            }
                                        }
                                    }) {
                                        Text(month)
                                            .font(.body)
                                            .fontWeight(.medium)
                                            .foregroundColor(selectedMonth == month ? .white : .white)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 50)
                                            .background(
                                                RoundedRectangle(cornerRadius: 15)
                                                    .fill(selectedMonth == month ? Color.orange : Color.black.opacity(0.4))
                                            )
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                            
                            if showError {
                                Text("Try again! 💕")
                                    .foregroundColor(.red)
                                    .font(.caption)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding()
                        
                    } else if currentQuestion == 2 {
                        // Day question
                        VStack(spacing: 25) {
                            Text("❓ Second Question")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            
                            Text("What day of the week was it?")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.black.opacity(0.3))
                                )
                            
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 15) {
                                ForEach(daysOfWeek, id: \.self) { day in
                                    Button(action: {
                                        selectedDay = day
                                        if day == "Monday" {
                                            withAnimation(.easeInOut(duration: 0.5)) {
                                                currentQuestion = 3
                                            }
                                        } else {
                                            showError = true
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                                showError = false
                                            }
                                        }
                                    }) {
                                        Text(day)
                                            .font(.body)
                                            .fontWeight(.medium)
                                            .foregroundColor(selectedDay == day ? .white : .white)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 50)
                                            .background(
                                                RoundedRectangle(cornerRadius: 15)
                                                    .fill(selectedDay == day ? Color.orange : Color.black.opacity(0.4))
                                            )
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                            
                            if showError {
                                Text("Try again! 💕")
                                    .foregroundColor(.red)
                                    .font(.caption)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding()
                        
                    } else if currentQuestion == 3 {
                        // Success page
                        VStack(spacing: 30) {
                            Text("🎉 Congratulations!")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            
                            Text("You are absolutely right!")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.black.opacity(0.3))
                                )
                            
                            Text("It was October 7")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.pink)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.pink.opacity(0.1))
                                )
                            

                            
                            Text("So the date code would be 1007, huh? 🤔")
                                .font(.headline)
                                .foregroundColor(.orange)
                                .multilineTextAlignment(.center)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.orange.opacity(0.2))
                                )
                            
                            HStack {
                                Spacer()
                                Text("CODE: E")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.black)
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 15)
                                            .fill(Color.white)
                                            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                                    )
                                Spacer()
                            }
                            
                            Button("Done") {
                                dismiss()
                            }
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .frame(width: 120, height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 25)
                                    .fill(Color.orange)
                            )
                            .buttonStyle(ScaleButtonStyle())
        }
        .padding()
                    }
                }
            }
            .navigationTitle("❓ Bonus Question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// NEW: Game Hub and Game Views for Fake Side
struct GameHubView: View {
    let lockApp: () -> Void
    @State private var selectedGame: GameType? = nil
    
    enum GameType: Identifiable {
        case tictactoe, fourinarow, g2048, minesweeper, rps
        var id: Int { hashValue }
        var title: String {
            switch self {
            case .tictactoe: return "Tic Tac Toe"
            case .fourinarow: return "Four in a Row"
            case .g2048: return "2048"
            case .minesweeper: return "Minesweeper"
            case .rps: return "Rock Paper Scissors"
            }
        }
        var subtitle: String {
            switch self {
            case .tictactoe: return "Classic 3x3 grid game"
            case .fourinarow: return "Connect four in a row to win"
            case .g2048: return "Slide tiles to reach 2048"
            case .minesweeper: return "Find all the mines without blowing up!"
            case .rps: return "Rock, Paper, or Scissors? Make your choice!"
            }
        }
        var color: Color {
            switch self {
            case .tictactoe: return .blue
            case .fourinarow: return .purple
            case .g2048: return .orange
            case .minesweeper: return .gray
            case .rps: return .green
            }
        }
    }
    
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [Color.gray.opacity(0.2), Color.black.opacity(0.5)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            VStack(spacing: 32) {
                Text("Game Hub")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 60)
                VStack(spacing: 20) {
                    NavigationButton(title: GameType.tictactoe.title, subtitle: GameType.tictactoe.subtitle, color: GameType.tictactoe.color) {
                        selectedGame = .tictactoe
                    }
                    NavigationButton(title: GameType.fourinarow.title, subtitle: GameType.fourinarow.subtitle, color: GameType.fourinarow.color) {
                        selectedGame = .fourinarow
                    }
                    NavigationButton(title: GameType.minesweeper.title, subtitle: GameType.minesweeper.subtitle, color: GameType.minesweeper.color) {
                        selectedGame = .minesweeper
                    }
                    NavigationButton(title: GameType.g2048.title, subtitle: GameType.g2048.subtitle, color: GameType.g2048.color) {
                        selectedGame = .g2048
                    }
                    NavigationButton(title: GameType.rps.title, subtitle: GameType.rps.subtitle, color: GameType.rps.color) {
                        selectedGame = .rps
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 80)
            VStack {
                Spacer()
                Button(action: lockApp) {
                    Text("Back to Calculator")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.gray.opacity(0.7)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(Color.black, lineWidth: 3)
                        )
                }
                .padding(.bottom, 32)
            }
            .sheet(item: $selectedGame) { game in
                switch game {
                case .tictactoe:
                    TicTacToeView(onBack: { selectedGame = nil })
                case .fourinarow:
                    FourInARowView(onBack: { selectedGame = nil })
                case .g2048:
                    Game2048View(onBack: { selectedGame = nil })
                case .minesweeper:
                    MinesweeperView(onBack: { selectedGame = nil })
                case .rps:
                    RockPaperScissorsView(onBack: { selectedGame = nil })
                }
            }
        }
    }
}

// Tic Tac Toe Implementation
struct TicTacToeView: View {
    let onBack: () -> Void
    // Rank system placeholder
    @State private var rank: Int = 0 // 0: Easy, 1: Medium, 2: Hard
    @State private var points: Int = 0
    @State private var board: [String] = Array(repeating: "", count: 9)
    @State private var currentPlayer: String = "X" // X is player, O is bot
    @State private var gameOver: Bool = false
    @State private var winner: String = ""
    @State private var showResult: Bool = false
    
    let ranks = ["Easy", "Medium", "Hard"]
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Points: \(points)")
                    .font(.headline)
                    .foregroundColor(.orange)
                Spacer()
                Text("Level: \(ranks[rank])")
                    .font(.headline)
                    .foregroundColor(.gray)
            }
            .padding(.horizontal)
            // Rank display
            HStack(spacing: 16) {
                ForEach(0..<ranks.count, id: \.self) { i in
                    Text(ranks[i])
                        .font(.headline)
                        .fontWeight(rank == i ? .bold : .regular)
                        .foregroundColor(rank == i ? .orange : .gray)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(rank == i ? Color.orange.opacity(0.2) : Color.clear))
                }
            }
            
            Text("Tic Tac Toe")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Get three in a row on a 3x3 grid. Classic strategy game!")
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            // Game board
            VStack(spacing: 4) {
                ForEach(0..<3) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<3) { col in
                            let index = row * 3 + col
                            Button(action: {
                                if board[index].isEmpty && !gameOver && currentPlayer == "X" {
                                    makeMove(at: index)
                                }
                            }) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.blue.opacity(0.3))
                                        .frame(width: 80, height: 80)
                                    Text(board[index])
                                        .font(.system(size: 40, weight: .bold))
                                        .foregroundColor(board[index] == "X" ? .blue : .red)
                                }
                            }
                            .disabled(board[index] != "" || gameOver || currentPlayer != "X")
                        }
                    }
                }
            }
            .padding()
            
            if gameOver {
                VStack(spacing: 10) {
                    Text(winner.isEmpty ? "It's a tie!" : "\(winner) wins!")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(winner == "X" ? .blue : .red)
                    
                    HStack(spacing: 20) {
                        Button("Play Again") {
                            resetGame()
                        }
                        .font(.headline)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.7)))
                        .foregroundColor(.white)
                        
                        Button("Back to Game Hub", action: onBack)
                            .font(.headline)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 15).fill(Color.blue.opacity(0.7)))
                            .foregroundColor(.white)
                    }
                    .onAppear {
                        if !winner.isEmpty {
                            if winner == "X" { points += 1 }
                            else { points = max(0, points - 1) }
                        }
                    }
                }
            } else {
                Text("Current Player: \(currentPlayer)")
                    .font(.headline)
                    .foregroundColor(currentPlayer == "X" ? .blue : .red)
                
                Button("Back to Game Hub", action: onBack)
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.blue.opacity(0.7)))
                    .foregroundColor(.white)
            }
        }
        .padding()
        .onAppear {
            resetGame()
        }
    }
    
    private func makeMove(at index: Int) {
        board[index] = currentPlayer
        
        if checkWinner() {
            gameOver = true
            winner = currentPlayer
            updateRank(winner == "X")
            return
        }
        
        if board.allSatisfy({ !$0.isEmpty }) {
            gameOver = true
            updateRank(false) // Tie
            return
        }
        
        currentPlayer = currentPlayer == "X" ? "O" : "X"
        
        // Bot's turn
        if currentPlayer == "O" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                makeBotMove()
            }
        }
    }
    
    private func makeBotMove() {
        let availableMoves = board.enumerated().filter { $0.element.isEmpty }.map { $0.offset }
        
        guard !availableMoves.isEmpty else { return }
        
        let move: Int
        
        switch rank {
        case 0: // Easy - mostly random but can win if obvious
            if Double.random(in: 0...1) < 0.8 {
                move = availableMoves.randomElement()!
            } else {
                move = findBestMove()
            }
        case 1: // Medium - more strategic but not perfect
            if Double.random(in: 0...1) < 0.4 {
                move = availableMoves.randomElement()!
            } else {
                move = findBestMove()
            }
        case 2: // Hard - always strategic
            move = findBestMove()
        default:
            move = availableMoves.randomElement()!
        }
        
        makeMove(at: move)
    }
    
    private func findBestMove() -> Int {
        let availableMoves = board.enumerated().filter { $0.element.isEmpty }.map { $0.offset }
        
        // Check for winning move
        for move in availableMoves {
            var testBoard = board
            testBoard[move] = "O"
            if checkWinnerForBoard(testBoard) == "O" {
                return move
            }
        }
        
        // Check for blocking move
        for move in availableMoves {
            var testBoard = board
            testBoard[move] = "X"
            if checkWinnerForBoard(testBoard) == "X" {
                return move
            }
        }
        
        // Prefer center, then corners, then edges
        let center = 4
        let corners = [0, 2, 6, 8]
        let edges = [1, 3, 5, 7]
        
        if availableMoves.contains(center) {
            return center
        }
        
        let availableCorners = corners.filter { availableMoves.contains($0) }
        if !availableCorners.isEmpty {
            return availableCorners.randomElement()!
        }
        
        let availableEdges = edges.filter { availableMoves.contains($0) }
        if !availableEdges.isEmpty {
            return availableEdges.randomElement()!
        }
        
        return availableMoves.randomElement()!
    }
    
    private func checkWinner() -> Bool {
        return checkWinnerForBoard(board) != nil
    }
    
    private func checkWinnerForBoard(_ board: [String]) -> String? {
        let lines = [
            [0, 1, 2], [3, 4, 5], [6, 7, 8], // rows
            [0, 3, 6], [1, 4, 7], [2, 5, 8], // columns
            [0, 4, 8], [2, 4, 6] // diagonals
        ]
        
        for line in lines {
            if board[line[0]] != "" && board[line[0]] == board[line[1]] && board[line[1]] == board[line[2]] {
                return board[line[0]]
            }
        }
        return nil
    }
    
    private func updateRank(_ playerWon: Bool) {
        if playerWon && rank < 2 {
            rank += 1
        } else if !playerWon && rank > 0 {
            rank -= 1
        }
    }
    
    private func resetGame() {
        board = Array(repeating: "", count: 9)
        currentPlayer = "X"
        gameOver = false
        winner = ""
    }
}

// Rock Paper Scissors Implementation
struct RockPaperScissorsView: View {
    let onBack: () -> Void
    @State private var playerChoice: String = ""
    @State private var botChoice: String = ""
    @State private var result: String = ""
    @State private var showResult: Bool = false
    @State private var playerScore: Int = 0
    @State private var botScore: Int = 0
    @State private var roundCount: Int = 0
    
    let choices = ["Rock", "Paper", "Scissors"]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Rock Paper Scissors")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Choose rock, paper, or scissors. Outsmart your opponent!")
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            // Score display
            HStack(spacing: 40) {
                VStack {
                    Text("You")
                        .font(.headline)
                        .foregroundColor(.blue)
                    Text("\(playerScore)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }
                
                VStack {
                    Text("Bot")
                        .font(.headline)
                        .foregroundColor(.red)
                    Text("\(botScore)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }
            }
            .padding()
            
            if showResult {
                VStack(spacing: 15) {
                    HStack(spacing: 30) {
                        VStack {
                            Text("You chose:")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text(playerChoice)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                        
                        VStack {
                            Text("Bot chose:")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text(botChoice)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                        }
                    }
                    
                    Text(result)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(result.contains("Win") ? .green : result.contains("Lose") ? .red : .orange)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.black.opacity(0.3)))
                }
                .padding()
            }
            
            // Choice buttons
            if !showResult {
                VStack(spacing: 15) {
                    ForEach(choices, id: \.self) { choice in
                        Button(action: {
                            playRound(playerChoice: choice)
                        }) {
                            Text(choice)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.green.opacity(0.7))
                                )
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.horizontal)
            }
            
            HStack(spacing: 20) {
                if showResult {
                    Button("Next Round") {
                        showResult = false
                    }
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.7)))
                    .foregroundColor(.white)
                }
                
                Button("Back to Game Hub", action: onBack)
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.7)))
                    .foregroundColor(.white)
            }
        }
        .padding()
    }
    
    private func playRound(playerChoice: String) {
        self.playerChoice = playerChoice
        botChoice = getBotChoice()
        
        let winner = determineWinner(player: playerChoice, bot: botChoice)
        result = winner
        
        if winner.contains("Win") {
            playerScore += 1
        } else if winner.contains("Lose") {
            botScore += 1
        }
        
        roundCount += 1
        showResult = true
    }
    
    private func getBotChoice() -> String {
        // Simple random choice - gives player fair chance to win
        return choices.randomElement()!
    }
    
    private func determineWinner(player: String, bot: String) -> String {
        if player == bot {
            return "It's a tie!"
        }
        
        let winningCombos = [
            ("Rock", "Scissors"),
            ("Paper", "Rock"),
            ("Scissors", "Paper")
        ]
        
        if winningCombos.contains(where: { $0.0 == player && $0.1 == bot }) {
            return "You Win!"
        } else {
            return "You Lose!"
        }
    }
}

// Four in a Row Implementation
struct FourInARowView: View {
    let onBack: () -> Void
    @State private var rank: Int = 0
    @State private var points: Int = 0
    @State private var gameOver: Bool = false
    @State private var currentPlayer: String = "X" // X is player, O is bot
    @State private var board: [[String]] = Array(repeating: Array(repeating: "", count: 7), count: 6)
    @State private var winner: String = ""
    let ranks = ["Easy", "Medium", "Hard"]
    let columns = 7
    let rows = 6
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Points: \(points)")
                    .font(.headline)
                    .foregroundColor(.orange)
                Spacer()
                Text("Level: \(ranks[rank])")
                    .font(.headline)
                    .foregroundColor(.gray)
            }
            .padding(.horizontal)
            // Rank display
            HStack(spacing: 16) {
                ForEach(0..<ranks.count, id: \.self) { i in
                    Text(ranks[i])
                        .font(.headline)
                        .fontWeight(rank == i ? .bold : .regular)
                        .foregroundColor(rank == i ? .orange : .gray)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(rank == i ? Color.orange.opacity(0.2) : Color.clear))
                }
            }
            
            Text("Four in a Row")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Connect four of your pieces in a row before your opponent does!")
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            // Game board
            VStack(spacing: 4) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<columns, id: \.self) { col in
                            Button(action: {
                                if !gameOver && currentPlayer == "X" {
                                    makeMove(in: col)
                                }
                            }) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.purple.opacity(0.3))
                                        .frame(width: 45, height: 45)
                                    if board[row][col] != "" {
                                        Circle()
                                            .fill(board[row][col] == "X" ? Color.blue : Color.red)
                                            .frame(width: 35, height: 35)
                                    }
                                }
                            }
                            .disabled(board[row][col] != "" || gameOver || currentPlayer != "X")
                        }
                    }
                }
            }
            .padding()
            
            if gameOver {
                VStack(spacing: 10) {
                    Text(winner.isEmpty ? "It's a tie!" : "\(winner) wins!")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(winner == "X" ? .blue : .red)
                    
                    HStack(spacing: 20) {
                        Button("Play Again") {
                            resetGame()
                        }
                        .font(.headline)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.7)))
                        .foregroundColor(.white)
                        
                        Button("Back to Game Hub", action: onBack)
                            .font(.headline)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 15).fill(Color.purple.opacity(0.7)))
                            .foregroundColor(.white)
                    }
                    .onAppear {
                        if !winner.isEmpty {
                            if winner == "X" { points += 1 }
                            else { points = max(0, points - 1) }
                        }
                    }
                }
            } else {
                Text("Current Player: \(currentPlayer)")
                    .font(.headline)
                    .foregroundColor(currentPlayer == "X" ? .blue : .red)
                
                Button("Back to Game Hub", action: onBack)
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.purple.opacity(0.7)))
                    .foregroundColor(.white)
            }
        }
        .padding()
        .onAppear {
            resetGame()
        }
    }
    
    private func makeMove(in column: Int) {
        guard let row = getLowestEmptyRow(in: column) else { return }
        
        board[row][column] = currentPlayer
        
        if checkWinner() {
            gameOver = true
            winner = currentPlayer
            updateRank(winner == "X")
            return
        }
        
        if isBoardFull() {
            gameOver = true
            updateRank(false) // Tie
            return
        }
        
        currentPlayer = currentPlayer == "X" ? "O" : "X"
        
        // Bot's turn
        if currentPlayer == "O" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                makeBotMove()
            }
        }
    }
    
    private func getLowestEmptyRow(in column: Int) -> Int? {
        for row in (0..<rows).reversed() {
            if board[row][column].isEmpty {
                return row
            }
        }
        return nil
    }
    
    private func makeBotMove() {
        let availableColumns = (0..<columns).filter { getLowestEmptyRow(in: $0) != nil }
        
        guard !availableColumns.isEmpty else { return }
        
        let column: Int
        
        switch rank {
        case 0: // Easy - mostly random but can win if obvious
            if Double.random(in: 0...1) < 0.7 {
                column = availableColumns.randomElement()!
            } else {
                column = findBestMove()
            }
        case 1: // Medium - more strategic but not perfect
            if Double.random(in: 0...1) < 0.3 {
                column = availableColumns.randomElement()!
            } else {
                column = findBestMove()
            }
        case 2: // Hard - always strategic
            column = findBestMove()
        default:
            column = availableColumns.randomElement()!
        }
        
        makeMove(in: column)
    }
    
    private func findBestMove() -> Int {
        let availableColumns = (0..<columns).filter { getLowestEmptyRow(in: $0) != nil }
        
        // Check for winning move
        for col in availableColumns {
            if let row = getLowestEmptyRow(in: col) {
                var testBoard = board
                testBoard[row][col] = "O"
                if checkWinnerForBoard(testBoard) == "O" {
                    return col
                }
            }
        }
        
        // Check for blocking move
        for col in availableColumns {
            if let row = getLowestEmptyRow(in: col) {
                var testBoard = board
                testBoard[row][col] = "X"
                if checkWinnerForBoard(testBoard) == "X" {
                    return col
                }
            }
        }
        
        // Prefer center columns
        let centerColumns = [3, 2, 4, 1, 5, 0, 6]
        for col in centerColumns {
            if availableColumns.contains(col) {
                return col
            }
        }
        
        return availableColumns.randomElement()!
    }
    
    private func checkWinner() -> Bool {
        return checkWinnerForBoard(board) != nil
    }
    
    private func checkWinnerForBoard(_ board: [[String]]) -> String? {
        // Check horizontal
        for row in 0..<rows {
            for col in 0..<(columns - 3) {
                if board[row][col] != "" &&
                   board[row][col] == board[row][col + 1] &&
                   board[row][col] == board[row][col + 2] &&
                   board[row][col] == board[row][col + 3] {
                    return board[row][col]
                }
            }
        }
        
        // Check vertical
        for row in 0..<(rows - 3) {
            for col in 0..<columns {
                if board[row][col] != "" &&
                   board[row][col] == board[row + 1][col] &&
                   board[row][col] == board[row + 2][col] &&
                   board[row][col] == board[row + 3][col] {
                    return board[row][col]
                }
            }
        }
        
        // Check diagonal (top-left to bottom-right)
        for row in 0..<(rows - 3) {
            for col in 0..<(columns - 3) {
                if board[row][col] != "" &&
                   board[row][col] == board[row + 1][col + 1] &&
                   board[row][col] == board[row + 2][col + 2] &&
                   board[row][col] == board[row + 3][col + 3] {
                    return board[row][col]
                }
            }
        }
        
        // Check diagonal (top-right to bottom-left)
        for row in 0..<(rows - 3) {
            for col in 3..<columns {
                if board[row][col] != "" &&
                   board[row][col] == board[row + 1][col - 1] &&
                   board[row][col] == board[row + 2][col - 2] &&
                   board[row][col] == board[row + 3][col - 3] {
                    return board[row][col]
                }
            }
        }
        
        return nil
    }
    
    private func isBoardFull() -> Bool {
        return board[0].allSatisfy { !$0.isEmpty }
    }
    
    private func updateRank(_ playerWon: Bool) {
        if playerWon && rank < 2 {
            rank += 1
        } else if !playerWon && rank > 0 {
            rank -= 1
        }
    }
    
    private func resetGame() {
        board = Array(repeating: Array(repeating: "", count: 7), count: 6)
        currentPlayer = "X"
        gameOver = false
        winner = ""
    }
}

// Replace FakeAnniversaryView with GameHubView
struct FakeAnniversaryView: View {
    let lockApp: () -> Void
    var body: some View {
        GameHubView(lockApp: lockApp)
    }
}

// 2048 Implementation
struct Game2048View: View {
    let onBack: () -> Void
    @State private var board: [[Int]] = Array(repeating: Array(repeating: 0, count: 4), count: 4)
    @State private var score: Int = 0
    @State private var gameOver: Bool = false
    @State private var won: Bool = false
    @State private var dragStart: CGPoint? = nil
    
    var body: some View {
        VStack(spacing: 16) {
            Text("2048")
                .font(.title)
                .fontWeight(.bold)
            Text("Score: \(score)")
                .font(.headline)
                .foregroundColor(.orange)
            Text("Use the arrow buttons to move the tiles.")
                .font(.subheadline)
                .foregroundColor(.gray)
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 320, height: 320)
                VStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { row in
                        HStack(spacing: 6) {
                            ForEach(0..<4, id: \.self) { col in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(tileColor(board[row][col]))
                                        .frame(width: 70, height: 70)
                                    if board[row][col] > 0 {
                                        Text("\(board[row][col])")
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
            HStack(spacing: 20) {
                Button("⬅️") { move(.left) }
                Button("⬆️") { move(.up) }
                Button("⬇️") { move(.down) }
                Button("➡️") { move(.right) }
            }
            .font(.largeTitle)
            .disabled(gameOver || won)
            if won {
                Text("You reached 2048! 🎉")
                    .font(.title2)
                    .foregroundColor(.green)
            } else if gameOver {
                Text("Game Over!")
                    .font(.title2)
                    .foregroundColor(.red)
            }
            HStack(spacing: 20) {
                Button("Restart") { resetGame() }
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.orange.opacity(0.7)))
                    .foregroundColor(.white)
                Button("Back to Game Hub", action: onBack)
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.orange.opacity(0.7)))
                    .foregroundColor(.white)
            }
        }
        .padding()
        .onAppear { resetGame() }
    }
    
    enum Direction { case up, down, left, right }
    
    private func move(_ direction: Direction) {
        guard !gameOver && !won else { return }
        var moved = false
        var newBoard = board
        var newScore = score
        func slideAndMerge(_ line: [Int]) -> ([Int], Int) {
            let tiles = line.filter { $0 != 0 }
            var merged: [Int] = []
            var i = 0
            var addScore = 0
            while i < tiles.count {
                if i+1 < tiles.count && tiles[i] == tiles[i+1] {
                    merged.append(tiles[i]*2)
                    addScore += tiles[i]*2
                    i += 2
                } else {
                    merged.append(tiles[i])
                    i += 1
                }
            }
            while merged.count < 4 { merged.append(0) }
            return (merged, addScore)
        }
        switch direction {
        case .left:
            for row in 0..<4 {
                let (merged, addScore) = slideAndMerge(board[row])
                if merged != board[row] { moved = true }
                newBoard[row] = merged
                newScore += addScore
            }
        case .right:
            for row in 0..<4 {
                let reversed = Array(board[row].reversed())
                let (merged, addScore) = slideAndMerge(reversed)
                let mergedReversed = Array(merged.reversed())
                if mergedReversed != board[row] { moved = true }
                newBoard[row] = mergedReversed
                newScore += addScore
            }
        case .up:
            for col in 0..<4 {
                let line = (0..<4).map { board[$0][col] }
                let (merged, addScore) = slideAndMerge(line)
                for row in 0..<4 { if newBoard[row][col] != merged[row] { moved = true }; newBoard[row][col] = merged[row] }
                newScore += addScore
            }
        case .down:
            for col in 0..<4 {
                let line = (0..<4).map { board[$0][col] }.reversed()
                let (merged, addScore) = slideAndMerge(Array(line))
                let mergedReversed = Array(merged.reversed())
                for row in 0..<4 { if newBoard[row][col] != mergedReversed[row] { moved = true }; newBoard[row][col] = mergedReversed[row] }
                newScore += addScore
            }
        }
        if moved {
            board = newBoard
            score = newScore
            addRandomTile()
            checkGameState()
        }
    }
    
    private func addRandomTile() {
        var empty: [(Int, Int)] = []
        for row in 0..<4 {
            for col in 0..<4 {
                if board[row][col] == 0 { empty.append((row, col)) }
            }
        }
        if let spot = empty.randomElement() {
            board[spot.0][spot.1] = Int.random(in: 0...9) == 0 ? 4 : 2
        }
    }
    
    private func checkGameState() {
        for row in 0..<4 {
            for col in 0..<4 {
                if board[row][col] == 2048 { won = true; return }
            }
        }
        // Check for moves
        for row in 0..<4 {
            for col in 0..<4 {
                if board[row][col] == 0 { return }
                if col < 3 && board[row][col] == board[row][col+1] { return }
                if row < 3 && board[row][col] == board[row+1][col] { return }
            }
        }
        gameOver = true
    }
    
    private func resetGame() {
        board = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        score = 0
        gameOver = false
        won = false
        addRandomTile()
        addRandomTile()
    }
    
    private func tileColor(_ value: Int) -> Color {
        switch value {
        case 0: return Color.orange.opacity(0.1)
        case 2: return Color.orange.opacity(0.3)
        case 4: return Color.orange.opacity(0.4)
        case 8: return Color.orange.opacity(0.5)
        case 16: return Color.orange.opacity(0.6)
        case 32: return Color.orange.opacity(0.7)
        case 64: return Color.orange.opacity(0.8)
        case 128: return Color.orange.opacity(0.9)
        case 256: return Color.orange
        case 512: return Color.red.opacity(0.7)
        case 1024: return Color.red.opacity(0.8)
        case 2048: return Color.green
        default: return Color.black
        }
    }
}

// Minesweeper Implementation
struct MinesweeperView: View {
    let onBack: () -> Void
    @State private var level: Int = 0 // 0: Easy, 1: Medium, 2: Hard
    @State private var points: Int = 0
    let levels = [
        (name: "Easy", size: 6, mines: 6),
        (name: "Medium", size: 8, mines: 14),
        (name: "Hard", size: 10, mines: 25)
    ]
    @State private var board: [[Cell]]
    @State private var revealed: [[Bool]]
    @State private var flagged: [[Bool]]
    @State private var gameOver: Bool = false
    @State private var won: Bool = false
    @State private var firstTap: Bool = true
    @State private var flagMode: Bool = false
    
    struct Cell: Equatable {
        var isMine: Bool = false
        var adjacent: Int = 0
    }
    
    init(onBack: @escaping () -> Void) {
        self.onBack = onBack
        let size = 6 // default to Easy
        let emptyBoard = Array(repeating: Array(repeating: Cell(), count: size), count: size)
        let emptyBool = Array(repeating: Array(repeating: false, count: size), count: size)
        _board = State(initialValue: emptyBoard)
        _revealed = State(initialValue: emptyBool)
        _flagged = State(initialValue: emptyBool)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Points: \(points)")
                    .font(.headline)
                    .foregroundColor(.orange)
                Spacer()
                Text("Level: \(levels[level].name)")
                    .font(.headline)
                    .foregroundColor(.gray)
            }
            .padding(.horizontal)
            // Flag mode toggle
            Button(action: { flagMode.toggle() }) {
                HStack {
                    Text(flagMode ? "🚩 Flag Mode ON" : "🚩 Flag Mode OFF")
                        .font(.headline)
                        .foregroundColor(flagMode ? .red : .gray)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 10).fill(flagMode ? Color.red.opacity(0.15) : Color.gray.opacity(0.15)))
            }
            .padding(.bottom, 4)
            Text("Minesweeper")
                .font(.title)
                .fontWeight(.bold)
            let size = levels[level].size
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: CGFloat(size) * 44 + 8, height: CGFloat(size) * 44 + 8)
                VStack(spacing: 2) {
                    ForEach(0..<size, id: \ .self) { row in
                        HStack(spacing: 2) {
                            ForEach(0..<size, id: \ .self) { col in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(row < board.count && col < board[row].count && revealed.count > row && revealed[row].count > col ? (revealed[row][col] ? Color.gray.opacity(0.3) : Color.gray.opacity(0.7)) : Color.gray.opacity(0.7))
                                        .frame(width: 44, height: 44)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6)
                                                .stroke((row < flagged.count && col < flagged[row].count && flagged[row][col]) ? Color.red : Color.clear, lineWidth: 3)
                                        )
                                    if row < board.count && col < board[row].count && row < revealed.count && col < revealed[row].count && revealed[row][col] {
                                        if board[row][col].isMine {
                                            Text("💣")
                                                .font(.title2)
                                        } else if board[row][col].adjacent > 0 {
                                            Text("\(board[row][col].adjacent)")
                                                .font(.title2)
                                                .foregroundColor(.blue)
                                        }
                                    } else if row < flagged.count && col < flagged[row].count && flagged[row][col] {
                                        Text("🚩")
                                            .font(.title2)
                                    }
                                }
                                .onTapGesture {
                                    if !gameOver && !won {
                                        if flagMode {
                                            if row < flagged.count && col < flagged[row].count {
                                                flagged[row][col].toggle()
                                            }
                                        } else {
                                            handleTap(row: row, col: col)
                                        }
                                    }
                                }
                                .onLongPressGesture {
                                    if !gameOver && !won {
                                        if row < flagged.count && col < flagged[row].count {
                                            flagged[row][col].toggle()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
            if won {
                Text("You found all the mines! 🎉")
                    .font(.title2)
                    .foregroundColor(.green)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if level < 2 { level += 1 }
                        points += 1
                        resetGame()
                    }
                }
            } else if gameOver {
                Text("Boom! You hit a mine.")
                    .font(.title2)
                    .foregroundColor(.red)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if level > 0 { level -= 1 }
                        points = max(0, points - 1)
                        resetGame()
                    }
                }
            }
            HStack(spacing: 20) {
                Button("Restart") { resetGame() }
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.gray.opacity(0.7)))
                    .foregroundColor(.white)
                Button("Back to Game Hub", action: onBack)
                    .font(.headline)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.gray.opacity(0.7)))
                    .foregroundColor(.white)
            }
        }
        .padding()
        .onAppear { resetGame() }
        .onChange(of: level) { _ in resetGame() }
    }
    
    private func handleTap(row: Int, col: Int) {
        let size = levels[level].size
        guard row < size, col < size else { return }
        if firstTap {
            placeMines(excludeRow: row, excludeCol: col)
            firstTap = false
        }
        if board[row][col].isMine {
            revealed[row][col] = true
            gameOver = true
            revealAllMines()
            return
        }
        revealCell(row: row, col: col)
        checkWin()
    }
    
    private func revealCell(row: Int, col: Int) {
        let size = levels[level].size
        guard row >= 0, row < size, col >= 0, col < size else { return }
        guard !revealed[row][col], !flagged[row][col] else { return }
        revealed[row][col] = true
        if board[row][col].adjacent == 0 && !board[row][col].isMine {
            for dr in -1...1 {
                for dc in -1...1 {
                    if dr != 0 || dc != 0 {
                        revealCell(row: row+dr, col: col+dc)
                    }
                }
            }
        }
    }
    
    private func placeMines(excludeRow: Int, excludeCol: Int) {
        let size = levels[level].size
        let mineCount = levels[level].mines
        var positions: [(Int, Int)] = []
        for row in 0..<size {
            for col in 0..<size {
                if !(row == excludeRow && col == excludeCol) {
                    positions.append((row, col))
                }
            }
        }
        positions.shuffle()
        let minePositions = positions.prefix(mineCount)
        for (row, col) in minePositions {
            board[row][col].isMine = true
        }
        // Set adjacent counts
        for row in 0..<size {
            for col in 0..<size {
                if !board[row][col].isMine {
                    var count = 0
                    for dr in -1...1 {
                        for dc in -1...1 {
                            let nr = row+dr, nc = col+dc
                            if nr >= 0, nr < size, nc >= 0, nc < size, board[nr][nc].isMine {
                                count += 1
                            }
                        }
                    }
                    board[row][col].adjacent = count
                }
            }
        }
    }
    
    private func revealAllMines() {
        let size = levels[level].size
        for row in 0..<size {
            for col in 0..<size {
                if board[row][col].isMine {
                    revealed[row][col] = true
                }
            }
        }
    }
    
    private func checkWin() {
        let size = levels[level].size
        for row in 0..<size {
            for col in 0..<size {
                if !board[row][col].isMine && !revealed[row][col] {
                    return
                }
            }
        }
        won = true
    }
    
    private func resetGame() {
        let size = levels[level].size
        board = Array(repeating: Array(repeating: Cell(), count: size), count: size)
        revealed = Array(repeating: Array(repeating: false, count: size), count: size)
        flagged = Array(repeating: Array(repeating: false, count: size), count: size)
        gameOver = false
        won = false
        firstTap = true
    }
}

struct ScratchOffCouponView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var scratchedPoints: [CGPoint] = []
    @State private var isRevealed = false
    @State private var scratchProgress: Double = 0.0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Instruction section
                VStack(spacing: 15) {
                    Text("I have a special surprise for you!")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                    
                    Text("Follow the clues to find your gift 💝")
                        .font(.body)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    HStack(spacing: 20) {
                        Image(systemName: "hand.draw.fill")
                            .font(.title2)
                            .foregroundColor(.orange)
                        
                        Text("Drag your finger across the coupon")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.vertical, 5)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.black.opacity(0.3))
                )
                
                ZStack {
                    // The actual coupon underneath
                    VStack(spacing: 20) {
                        Text("🎫")
                            .font(.system(size: 60))
                        
                        Text("FREE MASSAGE")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Redeemable anytime")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.9))
                        
                        // Barcode placeholder
                        HStack(spacing: 2) {
                            ForEach(0..<20) { _ in
                                Rectangle()
                                    .fill(.white)
                                    .frame(width: 3)
                                    .frame(height: CGFloat.random(in: 20...60))
                            }
                        }
                        .padding(.vertical, 20)
                        
                        // Barcode number
                        Text("1007 0401 2025")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(.white)
                            .tracking(2)
                            .padding(.top, -10)
                        
                        Text("From: Preet")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        
                        Text("To: Anisha")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(40)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(
                                LinearGradient(
                                    colors: [.purple, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: .purple.opacity(0.3), radius: 20, x: 0, y: 10)
                    )
                    .padding(.horizontal, 20)
                    
                    // Scratch overlay
                    if !isRevealed {
                        ScratchOverlay(
                            scratchedPoints: $scratchedPoints,
                            scratchProgress: $scratchProgress,
                            isRevealed: $isRevealed
                        )
                    }
                }
                .frame(height: 400)
                
                if isRevealed {
                    VStack(spacing: 15) {
                        Text("💆‍♀️ Enjoy your relaxing massage! 💆‍♂️")
                            .font(.headline)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 15)
                                    .fill(Color.black.opacity(0.3))
                            )
                        
                        Button("Scratch Again") {
                            resetScratch()
                        }
                        .font(.headline)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.orange.opacity(0.7)))
                        .foregroundColor(.white)
                        
                        HStack {
                            Spacer()
                            Text("CODE: V")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 15)
                                        .fill(Color.white)
                                        .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                                )
                            Spacer()
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("🎫 Massage Coupon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func resetScratch() {
        withAnimation(.easeInOut(duration: 0.3)) {
            scratchedPoints = []
            scratchProgress = 0.0
            isRevealed = false
        }
    }
}

struct ScratchOverlay: View {
    @Binding var scratchedPoints: [CGPoint]
    @Binding var scratchProgress: Double
    @Binding var isRevealed: Bool
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Completely opaque scratch-off surface
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color.gray)
                    .padding(.horizontal, 20)
                
                // Heart pattern
                VStack(spacing: 15) {
                    HStack(spacing: 20) {
                        ForEach(0..<3) { _ in
                            Image(systemName: "heart.fill")
                                .font(.title)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    
                    HStack(spacing: 20) {
                        ForEach(0..<3) { _ in
                            Image(systemName: "heart.fill")
                                .font(.title)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    
                    HStack(spacing: 20) {
                        ForEach(0..<3) { _ in
                            Image(systemName: "heart.fill")
                                .font(.title)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                
                // Realistic scratch-off mask
                Canvas { context, size in
                    // Create scratch path with realistic physics
                    if scratchedPoints.count > 1 {
                        var path = Path()
                        path.move(to: scratchedPoints[0])
                        
                        // Create smooth curve through points
                        for i in 1..<scratchedPoints.count {
                            let current = scratchedPoints[i]
                            let previous = scratchedPoints[i-1]
                            
                            // Add some randomness to make it look more realistic
                            let midPoint = CGPoint(
                                x: (previous.x + current.x) / 2 + CGFloat.random(in: -3...3),
                                y: (previous.y + current.y) / 2 + CGFloat.random(in: -3...3)
                            )
                            
                            path.addQuadCurve(to: current, control: midPoint)
                        }
                        
                        // Apply scratch mask with varying width
                        context.blendMode = .destinationOut
                        context.stroke(path, with: .color(.clear), lineWidth: 25)
                        
                        // Add some smaller scratches for realism
                        for point in scratchedPoints {
                            let scratchRadius = CGFloat.random(in: 5...15)
                            let scratchRect = CGRect(
                                x: point.x - scratchRadius/2,
                                y: point.y - scratchRadius/2,
                                width: scratchRadius,
                                height: scratchRadius
                            )
                            context.fill(Path(ellipseIn: scratchRect), with: .color(.clear))
                        }
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let location = value.location
                            
                            // Only add points within the coupon bounds
                            let couponBounds = CGRect(
                                x: 20, // padding
                                y: 0,
                                width: geometry.size.width - 40, // minus padding
                                height: geometry.size.height
                            )
                            
                            if couponBounds.contains(location) {
                                scratchedPoints.append(location)
                                
                                // Limit points to prevent memory issues
                                if scratchedPoints.count > 1000 {
                                    scratchedPoints.removeFirst(100)
                                }
                                
                                // Calculate scratch progress based on area covered
                                let totalArea = couponBounds.width * couponBounds.height
                                let scratchedArea = Double(scratchedPoints.count) * 625 // Approximate area per point
                                scratchProgress = min(scratchedArea / totalArea, 1.0)
                                
                                // Haptic feedback
                                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                impactFeedback.impactOccurred()
                                
                                // Reveal if enough is scratched
                                if scratchProgress > 0.4 {
                                    withAnimation(.easeInOut(duration: 0.5)) {
                                        isRevealed = true
                                    }
                                }
                            }
                        }
                )
            }
        }
    }
}

// Keep the old CouponView for reference but rename it
struct CouponView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showPasscodeView = true
    @State private var showCouponView = false
    
    var body: some View {
        if showCouponView {
            ScratchOffCouponView()
        } else {
            PasscodeView(
                correctCode: "1007",
                onSuccess: {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        showCouponView = true
                    }
                },
                dismiss: { dismiss() }
            )
        }
    }
}

struct NewSectionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showUnlockPage = false
    @State private var showClue = false
    @State private var currentStep = 0
    @State private var showFinalMessage = false
    
    let treasureSteps = [
        "💎 A special gift awaits you...",
        "🔍 Look for something that holds papers and pens",
        "🏠 It's in the room where we spend time together",
        "📝 Check the drawers where work gets done",
        "✨ Your beautiful gift is waiting!"
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.mint.opacity(0.1), Color.cyan.opacity(0.1)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        // Header
                        VStack(spacing: 15) {
                            Text("💎 The Gift")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.mint, .cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: .mint.opacity(0.3), radius: 10, x: 0, y: 5)
                            
                            Text("A Treasure Hunt")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.mint)
                        }
                        .padding(.top, 20)
                        
                        // Treasure hunt content
                        VStack(spacing: 25) {
                            if !showUnlockPage && !showClue {
                                // Initial message
                                VStack(spacing: 20) {
                                    Text("🎁")
                                        .font(.system(size: 80))
                                        .scaleEffect(1.0)
                                        .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: UUID())
                                    
                                    Text("I have a special surprise for you!")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                        .multilineTextAlignment(.center)
                                    
                                    Text("Follow the clues to find your gift 💝")
                                        .font(.body)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                    
                                    Button("Start the Hunt! 🔍") {
                                        withAnimation(.easeInOut(duration: 0.5)) {
                                            showUnlockPage = true
                                        }
                                    }
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 60)
                                    .background(
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(
                                                LinearGradient(
                                                    colors: [.mint, .cyan],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                            .shadow(color: .mint.opacity(0.4), radius: 10, x: 0, y: 5)
                                    )
                                    .buttonStyle(ScaleButtonStyle())
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.white.opacity(0.9))
                                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                                )
                            } else if showUnlockPage && !showClue {
                                // Unlock page
                                UnlockGiftView(onUnlock: {
                                    withAnimation(.easeInOut(duration: 0.5)) {
                                        showUnlockPage = false
                                        showClue = true
                                    }
                                })
                            } else {
                                // Clue progression
                                VStack(spacing: 20) {
                                    Text("Clue \(currentStep + 1) of \(treasureSteps.count)")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(.mint)
                                        .padding(.horizontal, 15)
                                        .padding(.vertical, 5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(Color.mint.opacity(0.2))
                                        )
                                    
                                    Text(treasureSteps[currentStep])
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.black)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                    
                                    if currentStep < treasureSteps.count - 1 {
                                        Button("Next Clue ➡️") {
                                            withAnimation(.easeInOut(duration: 0.5)) {
                                                currentStep += 1
                                                if currentStep == treasureSteps.count - 1 {
                                                    showFinalMessage = true
                                                }
                                            }
                                        }
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 50)
                                        .background(
                                            RoundedRectangle(cornerRadius: 15)
                                                .fill(Color.mint)
                                                .shadow(color: .mint.opacity(0.4), radius: 8, x: 0, y: 4)
                                        )
                                        .buttonStyle(ScaleButtonStyle())
                                    } else {
                                        // Final message
                                        VStack(spacing: 15) {
                                            Text("🎉")
                                                .font(.system(size: 60))
                                            
                                            Text("Go find your beautiful gift!")
                                                .font(.title2)
                                                .fontWeight(.bold)
                                                .foregroundColor(.mint)
                                                .multilineTextAlignment(.center)
                                            
                                            Text("It's waiting for you in the desk drawer 💎")
                                                .font(.body)
                                                .foregroundColor(.black)
                                                .multilineTextAlignment(.center)
                                        }
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 20)
                                                .fill(Color.mint.opacity(0.1))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 20)
                                                        .stroke(Color.mint, lineWidth: 2)
                                                )
                                        )
                                    }
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.white.opacity(0.9))
                                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                                )
                            }
                        }
                        
                        Spacer(minLength: 50)
                    }
                    .padding()
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct UnlockGiftView: View {
    let onUnlock: () -> Void
    @State private var enteredCode = ""
    @State private var showError = false
    @State private var showHint = false
    @FocusState private var isTextFieldFocused: Bool
    
    let correctCode = "LOVE" // L-O-V-E from each section
    
    var body: some View {
        VStack(spacing: 25) {
            // Header
            VStack(spacing: 15) {
                Text("🔒")
                    .font(.system(size: 80))
                    .scaleEffect(1.0)
                    .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: UUID())
                
                Text("Unlock the Gift")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.mint)
                
                Text("Enter the secret code to reveal your treasure")
                    .font(.body)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
            }
            
            // Code input
            VStack(spacing: 20) {
                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { index in
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.mint.opacity(0.1))
                                .frame(width: 60, height: 60)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.mint, lineWidth: 2)
                                )
                            
                            if index < enteredCode.count {
                                Text(String(enteredCode[enteredCode.index(enteredCode.startIndex, offsetBy: index)]))
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.mint)
                            }
                        }
                    }
                }
                .onTapGesture {
                    isTextFieldFocused = true
                }
                
                // Hidden TextField for keyboard input
                TextField("", text: $enteredCode)
                    .opacity(0)
                    .frame(height: 0)
                    .autocapitalization(.allCharacters)
                    .disableAutocorrection(true)
                    .keyboardType(.alphabet)
                    .focused($isTextFieldFocused)
                    .onChange(of: enteredCode) { newValue in
                        enteredCode = String(newValue.prefix(4)).uppercased()
                        if enteredCode.count == 4 {
                            if enteredCode == correctCode {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    onUnlock()
                                }
                            } else {
                                showError = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    showError = false
                                    enteredCode = ""
                                }
                            }
                        }
                    }
                
                Text("Tap the boxes above to enter code")
                    .font(.caption)
                    .foregroundColor(.primary)
                
                if showError {
                    Text("Incorrect code. Try again! 💕")
                        .foregroundColor(.red)
                        .font(.caption)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            
            // Hint section
            VStack(spacing: 15) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showHint.toggle()
                    }
                }) {
                    HStack {
                        Text("💡 Need a hint?")
                            .font(.headline)
                            .foregroundColor(.mint)
                        
                        Image(systemName: showHint ? "chevron.up" : "chevron.down")
                            .foregroundColor(.mint)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.mint.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.mint, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(ScaleButtonStyle())
                
                if showHint {
                    VStack(spacing: 12) {
                        Text("🔍 The Secret Code")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.mint)
                        
                        Text("Visit each section of the app and collect the hidden letters:")
                            .font(.body)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        VStack(spacing: 8) {
                            Text("💌 The Letter")
                                .font(.body)
                                .foregroundColor(.black)
                            
                            Text("📸 The Album")
                                .font(.body)
                                .foregroundColor(.black)
                            
                            Text("🎫 The Coupon")
                                .font(.body)
                                .foregroundColor(.black)
                            
                            Text("❓ Bonus Question")
                                .font(.body)
                                .foregroundColor(.black)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.gray.opacity(0.1))
                        )
                        
                        Text("Put them together to spell the magic word! ✨")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.white.opacity(0.9))
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.9))
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        )
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isTextFieldFocused = true
            }
        }
        .onTapGesture {
            isTextFieldFocused = true
        }
    }
}

struct AppInfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Header
                    VStack(spacing: 10) {
                        Text("ℹ️ App Information")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.mint)
                        
                        Text("The Surprise - Anniversary App")
                            .font(.headline)
                            .foregroundColor(.black)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.mint.opacity(0.2))
                    )
                    
                    // Build Information
                    VStack(alignment: .leading, spacing: 15) {
                        Text("📅 Build Information")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.mint)
                        
                        InfoRow(title: "Build Start Date", value: "06/23/25")
                        InfoRow(title: "Developer", value: "Preet Patel")
                        InfoRow(title: "App Version", value: "1.0.0")
                        InfoRow(title: "Platform", value: "iOS 17.0+")
                        InfoRow(title: "Framework", value: "SwiftUI")
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.black.opacity(0.3))
                    )
                    
                    // Code Statistics
                    VStack(alignment: .leading, spacing: 15) {
                        Text("📊 Code Statistics")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.mint)
                        
                        InfoRow(title: "Total Lines of Code", value: "3,501 lines")
                        InfoRow(title: "SwiftUI Views", value: "12+ components")
                        InfoRow(title: "Games Implemented", value: "5 games")
                        InfoRow(title: "Features", value: "Calculator, Album, Scratch-off, Games")
                        InfoRow(title: "Animations", value: "Confetti, Scratch effects")
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.black.opacity(0.3))
                    )
                    
                    // Technical Details
                    VStack(alignment: .leading, spacing: 15) {
                        Text("⚙️ Technical Details")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.mint)
                        
                        InfoRow(title: "Architecture", value: "MVVM with SwiftUI")
                        InfoRow(title: "State Management", value: "@State & @Binding")
                        InfoRow(title: "Gestures", value: "Drag, Tap, Long Press")
                        InfoRow(title: "Graphics", value: "Canvas API, Core Graphics")
                        InfoRow(title: "Haptics", value: "UIImpactFeedbackGenerator")
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.black.opacity(0.3))
                    )
                    

                    
                    // Developer Note
                    VStack(spacing: 10) {
                        Text("💕 Made with love for Anisha")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.pink)
                            .multilineTextAlignment(.center)
                        
                        Text("A special anniversary surprise combining technology and romance")
                            .font(.caption)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                            .italic()
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.pink.opacity(0.2))
                    )
                }
                .padding()
            }
            .navigationTitle("ℹ️ App Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ImagePreviewView: View {
    let imageName: String
    let imageIndex: Int
    let totalImages: Int
    let dismiss: () -> Void
    
    @State private var currentIndex: Int
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    
    init(imageName: String, imageIndex: Int, totalImages: Int, dismiss: @escaping () -> Void) {
        self.imageName = imageName
        self.imageIndex = imageIndex
        self.totalImages = totalImages
        self.dismiss = dismiss
        self._currentIndex = State(initialValue: imageIndex)
    }
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            // Debug background to ensure view is loading
            Color.black.opacity(0.1)
                .ignoresSafeArea()
            
            // Image
            GeometryReader { geometry in
                Image("photo\(currentIndex + 1)")
                    .resizable()
                    .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    print("Loading image: photo\(currentIndex + 1)")
                }
                    .gesture(
                        SimultaneousGesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    let delta = value / lastScale
                                    lastScale = value
                                    scale = min(max(scale * delta, 0.5), 3.0)
                                }
                                .onEnded { _ in
                                    lastScale = 1.0
                                },
                            DragGesture()
                                .onChanged { value in
                                    if scale > 1.0 {
                                        offset = CGSize(
                                            width: lastOffset.width + value.translation.width,
                                            height: lastOffset.height + value.translation.height
                                        )
                                    }
                                }
                                .onEnded { _ in
                                    lastOffset = offset
                                }
                        )
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            if scale > 1.0 {
                                scale = 1.0
                                offset = .zero
                                lastOffset = .zero
                            } else {
                                scale = 2.0
                            }
                        }
                    }
            }
            
            // Navigation controls
            VStack {
                // Top bar
                HStack {
                    Button(action: dismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.5)))
                    }
                    
                    Spacer()
                    
                    Text("\(currentIndex + 1) of \(totalImages)")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.black.opacity(0.5))
                        )
                    
                    Spacer()
                }
                .padding()
                
                Spacer()
                
                // Bottom navigation
                HStack {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentIndex = (currentIndex - 1 + totalImages) % totalImages
                        }
                    }) {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.5)))
                    }
                    .disabled(currentIndex == 0)
                    .opacity(currentIndex == 0 ? 0.3 : 1.0)
                    
                    Spacer()
                    
                    // Thumbnail strip
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(0..<totalImages, id: \.self) { index in
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        currentIndex = index
                                    }
                                }) {
                                    Image("photo\(index + 1)")
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 50, height: 50)
                                        .clipped()
                                        .cornerRadius(8)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(currentIndex == index ? Color.white : Color.clear, lineWidth: 2)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(height: 60)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentIndex = (currentIndex + 1) % totalImages
                        }
                    }) {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.5)))
                    }
                    .disabled(currentIndex == totalImages - 1)
                    .opacity(currentIndex == totalImages - 1 ? 0.3 : 1.0)
                }
                .padding()
            }
        }
        .onChange(of: currentIndex) { _ in
            // Reset zoom when changing images
            scale = 1.0
            offset = .zero
            lastOffset = .zero
        }
    }
}

struct PasscodeView: View {
    let correctCode: String
    let onSuccess: () -> Void
    let dismiss: () -> Void
    
    @State private var inputCode = ""
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.black.opacity(0.8), Color.purple.opacity(0.6)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 40) {
                    Spacer()
                    
                    // Header
                    VStack(spacing: 20) {
                        Text("🎫")
                            .font(.system(size: 80))
                        
                        Text("Special Access Required")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        
                        Text("A special code is required to access this coupon.")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        VStack(spacing: 8) {
                            Text("💡 Answer the bonus question")
                                .font(.headline)
                                .foregroundColor(.orange)
                                .multilineTextAlignment(.center)
                            
                            Text("to find the hidden code!")
                                .font(.headline)
                                .foregroundColor(.orange)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.orange.opacity(0.3))
                        )
                    }
                    
                    // Code input
                    VStack(spacing: 20) {
                        Text("Enter Code:")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        HStack(spacing: 12) {
                            ForEach(0..<4, id: \.self) { index in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.white.opacity(0.2))
                                        .frame(width: 60, height: 60)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(Color.white, lineWidth: 2)
                                        )
                                    
                                    if index < inputCode.count {
                                        Text("•")
                                            .font(.title)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                        }
                        
                        if showError {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.red)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    
                    // Number pad
                    VStack(spacing: 16) {
                        ForEach(0..<3) { row in
                            HStack(spacing: 16) {
                                ForEach(1...3, id: \.self) { col in
                                    let number = row * 3 + col
                                    Button(action: {
                                        if inputCode.count < 4 {
                                            inputCode += "\(number)"
                                            checkCode()
                                        }
                                    }) {
                                        Text("\(number)")
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                            .frame(width: 70, height: 70)
                                            .background(
                                                Circle()
                                                    .fill(
                                                        LinearGradient(
                                                            colors: [Color.blue.opacity(0.9), Color.blue.opacity(0.7)],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                            )
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                        }
                        
                        HStack(spacing: 16) {
                            Button(action: {
                                inputCode = ""
                                showError = false
                            }) {
                                Text("Clear")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .frame(width: 70, height: 70)
                                    .background(
                                        Circle()
                                            .fill(Color.red.opacity(0.7))
                                    )
                            }
                            .buttonStyle(ScaleButtonStyle())
                            
                            Button(action: {
                                if inputCode.count < 4 {
                                    inputCode += "0"
                                    checkCode()
                                }
                            }) {
                                Text("0")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .frame(width: 70, height: 70)
                                    .background(
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.blue.opacity(0.9), Color.blue.opacity(0.7)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                    )
                            }
                            .buttonStyle(ScaleButtonStyle())
                            
                            Button(action: {
                                if !inputCode.isEmpty {
                                    inputCode.removeLast()
                                    showError = false
                                }
                            }) {
                                Image(systemName: "delete.left")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .frame(width: 70, height: 70)
                                    .background(
                                        Circle()
                                            .fill(Color.orange.opacity(0.7))
                                    )
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("🎫 Coupon Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func checkCode() {
        if inputCode.count == 4 {
            if inputCode == correctCode {
                withAnimation(.easeInOut(duration: 0.3)) {
                    onSuccess()
                }
            } else {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showError = true
                    errorMessage = "Incorrect code. Try again!"
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showError = false
                        inputCode = ""
                    }
                }
            }
        }
    }
}



struct InfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.body)
                .foregroundColor(.black)
            Spacer()
            Text(value)
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.black)
        }
    }
}

#Preview {
    ContentView()
}
