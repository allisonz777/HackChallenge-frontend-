import SwiftUI
import Combine

struct PomodoroView: View {
    private let focusDuration = 25 * 60 // 25 minutes in seconds
    @State private var timeRemaining = 25*60
    @State private var isRunning = false
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    private var formattedTime: String {
        let minutes = timeRemaining / 60
        let seconds = timeRemaining % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    var body : some View {
        NavigationStack {
            VStack (spacing: 16){
                Text("Pomodoro").font(.title2.bold())
                ZStack{
                    Circle()
                        .fill(Color(.systemGray5))
                        .frame(width: 210, height: 210)
                    Text(formattedTime)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                }
                Text("Focus Time").font(.title2.bold())
                //bear figure placeholder
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray5))
                    .frame(width: 180, height: 110)
                    .overlay(Text("Bear Figure").font(.subheadline))
                //Button for pause
                VStack{
                    Button {
                        isRunning.toggle()
                    } label: {
                        Text(isRunning ? "Pause" : "Start")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Capsule().fill(Color(UIColor.hack.red)))
                    }
                }
                //Button for reset
                Button {
                    isRunning = false
                    timeRemaining = focusDuration
                } label: {
                    Text("Reset")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Capsule().fill(Color(UIColor.hack.red)))
                }
            }
            .padding(.horizontal, 32)
        }
        .onReceive(timer) {_ in
            guard isRunning else { return }
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                isRunning = false
            }
        }
    }
}

#Preview {
    PomodoroView()
}
