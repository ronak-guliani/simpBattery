//
//  ContentView.swift
//  simpBattery
//
//  Created by Ronak Guliani on 12/8/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "battery.100")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("simpBattery")
                .font(.title)
                .fontWeight(.semibold)
            Text("Running in menu bar")
                .foregroundStyle(.secondary)
        }
        .padding(40)
    }
}

#Preview {
    ContentView()
}
