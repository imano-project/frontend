//
//  IMANO_WidgetBundle.swift
//  IMANO-Widget
//
//  Created by 2230220 on 2026/12/01.
//

import WidgetKit
import SwiftUI

@main
struct IMANO_WidgetBundle: WidgetBundle {
    var body: some Widget {
        IMANO_Widget()
        IMANO_WidgetControl()
        IMANO_WidgetLiveActivity()
    }
}
