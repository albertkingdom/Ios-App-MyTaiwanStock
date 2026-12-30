//
//  StockWidgetBundle.swift
//  StockWidget
//

import SwiftUI
import WidgetKit

@main
struct StockWidgetBundle: WidgetBundle {
    var body: some Widget {
        StockWidget()
        LockScreenQuoteWidget()
    }
}
