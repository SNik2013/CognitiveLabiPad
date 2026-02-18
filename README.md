# CognitiveLab – iPad App

A native SwiftUI iPad app implementing the same 13 cognitive tests as the web version.

## Setup in Xcode

1. Open **Xcode → File → New → Project**
2. Choose **iOS → App**
3. Product Name: `CognitiveLab`
4. Interface: **SwiftUI**, Language: **Swift**
5. Set Deployment Target to **iOS 16.0**
6. In the project navigator, delete the auto-generated `ContentView.swift`
7. Drag-and-drop all `.swift` files from this repository into the project, preserving the folder structure
8. In **Signing & Capabilities**, set your team
9. Run on an iPad simulator or device

## Requirements

- Xcode 14+
- iOS 16+ / iPadOS 16+
- Swift 5.7+

## Tests Included

| # | Test | Category |
|---|------|----------|
| 1 | Digit Span | Working Memory |
| 2 | Corsi Block-Tapping | Spatial Memory |
| 3 | Brown–Peterson Task | Forgetting Curve |
| 4 | Sternberg Item-Recognition | Item Recognition |
| 5 | Letter–Number Sequencing | Sequencing |
| 6 | Serial Reversal Tasks | Executive Function |
| 7 | PASAT | Processing Speed |
| 8 | Operation Span (O-Span) | Complex Span |
| 9 | Reading Span | Complex Span |
| 10 | Counting Span | Complex Span |
| 11 | Visuospatial Reordering | Spatial Memory |
| 12 | N-Back Task | Updating |
| 13 | Recognition Memory | Long-term Memory |
