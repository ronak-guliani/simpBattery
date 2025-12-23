//
//  simpBatteryApp.swift
//  simpBattery
//
//  Created by Ronak Guliani on 12/8/25.
//

import SwiftUI
import IOKit.ps

@main
struct simpBatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var batteryTimer: Timer?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create menu bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        // Initial update
        updateBatteryStatus()
        
        // Update every 60 seconds
        batteryTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateBatteryStatus()
        }
        
        // Setup menu
        setupMenu()
        
        // Hide dock icon since this is a menu bar app
        NSApp.setActivationPolicy(.accessory)
    }
    
    func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem?.menu = menu
    }
    
    @objc func quitApp() {
        NSApp.terminate(nil)
    }
    
    func updateBatteryStatus() {
        let batteryInfo = getBatteryInfo()
        let percentage = batteryInfo.percentage
        let isCharging = batteryInfo.isCharging
        
        // Create the compact battery icon with percentage inside
        if let button = statusItem?.button {
            button.image = createBatteryImage(percentage: percentage, isCharging: isCharging)
        }
    }
    
    func getBatteryInfo() -> (percentage: Int, isCharging: Bool) {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as Array
        
        for source in sources {
            if let info = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any] {
                if let capacity = info[kIOPSCurrentCapacityKey] as? Int {
                    // Check if charging or connected to power
                    let isCharging = info[kIOPSIsChargingKey] as? Bool ?? false
                    let powerSource = info[kIOPSPowerSourceStateKey] as? String
                    let isOnACPower = (powerSource == kIOPSACPowerValue)
                    
                    // Consider it "charging" if actively charging OR plugged in
                    return (capacity, isCharging || isOnACPower)
                }
            }
        }
        return (0, false)
    }
    
    func createBatteryImage(percentage: Int, isCharging: Bool) -> NSImage {
        let width: CGFloat = 34
        let height: CGFloat = 18
        
        let image = NSImage(size: NSSize(width: width, height: height))
        image.lockFocus()
        
        // Battery body dimensions
        let bodyWidth: CGFloat = 28
        let bodyHeight: CGFloat = 12
        let bodyX: CGFloat = 1
        let bodyY: CGFloat = (height - bodyHeight) / 2
        let cornerRadius: CGFloat = 2.5
        
        // Battery terminal (the nub on the right)
        let terminalWidth: CGFloat = 3
        let terminalHeight: CGFloat = 5
        let terminalX: CGFloat = bodyX + bodyWidth
        let terminalY: CGFloat = (height - terminalHeight) / 2
        
        // Use white for better visibility
        let strokeColor = NSColor.white
        let fillColor = NSColor.white
        
        // Draw battery outline
        strokeColor.setStroke()
        let bodyRect = NSRect(x: bodyX, y: bodyY, width: bodyWidth, height: bodyHeight)
        let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: cornerRadius, yRadius: cornerRadius)
        bodyPath.lineWidth = 1.5
        bodyPath.stroke()
        
        // Draw terminal
        let terminalRect = NSRect(x: terminalX, y: terminalY, width: terminalWidth, height: terminalHeight)
        let terminalPath = NSBezierPath(roundedRect: terminalRect, xRadius: 1, yRadius: 1)
        fillColor.setFill()
        terminalPath.fill()
        
        // Draw fill level inside battery
        let fillPadding: CGFloat = 2
        let maxFillWidth = bodyWidth - (fillPadding * 2)
        let fillWidth = maxFillWidth * CGFloat(percentage) / 100.0
        
        // Color based on charge level
        let levelColor: NSColor
        if isCharging {
            levelColor = NSColor(red: 0.1, green: 0.5, blue: 0.1, alpha: 1.0) // Darker green
        } else if percentage <= 10 {
            levelColor = NSColor.systemRed
        } else if percentage <= 20 {
            levelColor = NSColor.systemOrange
        } else {
            levelColor = fillColor.withAlphaComponent(0.5)
        }
        
        let fillRect = NSRect(
            x: bodyX + fillPadding,
            y: bodyY + fillPadding,
            width: fillWidth,
            height: bodyHeight - (fillPadding * 2)
        )
        levelColor.setFill()
        let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: 1, yRadius: 1)
        fillPath.fill()
        
        // Draw percentage text inside the battery
        let text = "\(percentage)"
        let fontSize: CGFloat = 9
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .bold)
        
        // White text for visibility
        let textColor = NSColor.white
        
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor
        ]
        
        let textSize = text.size(withAttributes: attributes)
        
        // If charging, shift text left to make room for bolt
        let textX: CGFloat
        if isCharging {
            textX = bodyX + (bodyWidth - textSize.width) / 2 - 4
        } else {
            textX = bodyX + (bodyWidth - textSize.width) / 2
        }
        let textY = bodyY + (bodyHeight - textSize.height) / 2
        
        text.draw(at: NSPoint(x: textX, y: textY), withAttributes: attributes)
        
        // Draw charging bolt inside battery if charging
        if isCharging {
            let boltPath = NSBezierPath()
            // Position bolt inside the battery, to the right of the percentage
            let boltCenterX = bodyX + (bodyWidth / 2) + textSize.width / 2 + 1
            let boltCenterY = height / 2
            let scale: CGFloat = 0.7
            
            // Lightning bolt shape centered around the point
            boltPath.move(to: NSPoint(x: boltCenterX + 1 * scale, y: boltCenterY + 5 * scale))
            boltPath.line(to: NSPoint(x: boltCenterX - 1 * scale, y: boltCenterY + 1 * scale))
            boltPath.line(to: NSPoint(x: boltCenterX + 0.5 * scale, y: boltCenterY + 1 * scale))
            boltPath.line(to: NSPoint(x: boltCenterX - 1 * scale, y: boltCenterY - 5 * scale))
            boltPath.line(to: NSPoint(x: boltCenterX + 2 * scale, y: boltCenterY - 0.5 * scale))
            boltPath.line(to: NSPoint(x: boltCenterX + 0.5 * scale, y: boltCenterY - 0.5 * scale))
            boltPath.close()
            
            NSColor.systemYellow.setFill()
            boltPath.fill()
        }
        
        image.unlockFocus()
        image.isTemplate = false // Keep colors
        return image
    }
}
