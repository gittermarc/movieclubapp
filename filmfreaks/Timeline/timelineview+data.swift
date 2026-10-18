//
//  timelineview+data.swift
//  filmfreaks
//

internal import SwiftUI

extension TimelineView {

    func refreshTimelineSnapshot() {
        let store = movieStore
        let context = store.ratingWriteContext
        viewModel.updateMovies(store.movies, context: context, contextIsCurrent: { [weak store] in
            store?.ratingWriteContext == context
        })
    }

    var monthFormatter: DateFormatter {
        let df = DateFormatter()
        df.locale = .current
        df.dateFormat = "LLLL yyyy"
        return df
    }

    var filterModeBinding: Binding<TimelineFilterMode> {
        Binding(
            get: { viewModel.filterMode },
            set: { viewModel.setFilterMode($0) }
        )
    }

    var selectedRangeBinding: Binding<TimelineTimeRange> {
        Binding(
            get: { viewModel.selectedRange },
            set: { viewModel.setSelectedRange($0) }
        )
    }

    var selectedYearBinding: Binding<Int> {
        Binding(
            get: { viewModel.selectedYear },
            set: { viewModel.setSelectedYear($0) }
        )
    }
}
