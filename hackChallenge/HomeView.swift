//
//  HomeView.swift
//  hackChallenge
//
//  Created by Allison Zhu on 12/4/26.
//

import SwiftUI

struct HomeView: View {
    
    @State var goalHr = 1
    @State var goalMin = 30
    @State var hours = 1
    @State var mins = 10
    
    private var progressValue: Double {
            let currentTotal = Double(hours * 60 + mins)
            let goalTotal = Double(goalHr * 60 + goalMin)
            return goalTotal > 0 ? (currentTotal / goalTotal) : 0.0
    }
    
    var body : some View {
        VStack {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 45)
                    .frame(maxWidth: .infinity, maxHeight: 395)
                    .foregroundColor(Color(UIColor.hack.red))
                    .ignoresSafeArea(edges: [.top, .horizontal])
                Text("\(hours):\(mins)")
                    .font(.system(size: 175, weight: .bold, design: .rounded))
                    .foregroundColor(Color(UIColor(red: 190/255, green: 59/255, blue: 59/255, alpha: 1)))
                    .padding(.leading, 30)
                    .padding(.top, 130)
                VStack(alignment: .leading) {
                    Text("StudyBuddy")
                        .foregroundColor(.white)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.bottom, 26)
                    Text(Date.now, style: .date)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(Color(UIColor.hack.gray))
                    Text("Time to")
                        .foregroundColor(.white)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                    Text("LOCK IN")
                        .foregroundColor(.white)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .padding(.bottom, 25)
                    Text("\(hours)H \(mins)m")
                        .foregroundColor(.white)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    Text("of your \(goalHr)H \(goalMin)m goal")
                        .foregroundColor(.white)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    ProgressView(value: progressValue)
                        .tint(.white)
                }
                .padding(.leading, 30)
                .padding(.trailing, 150)
                Image("computerbear")
                    .resizable()
                    .frame(width: 144, height: 144)
                    .padding(.leading, 250)
                    .padding(.top, 240)
            }
            Spacer()
//            WeekCheckBar(completed: weekCompleted, todayIndex: todayIndex)
        }
        .background(Color(UIColor.hack.background))
    }
}

#Preview {
    HomeView()
}
