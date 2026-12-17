//
//  FastisCurrentValueView.swift
//  Fastis
//
//  Created by Ilya Kharlamov on 10.04.2020.
//  Copyright © 2020 DIGITAL RETAIL TECHNOLOGIES, S.L. All rights reserved.
//

import UIKit
import JTAppleCalendar

final class CurrentValueView<Value: FastisValue>: UIView {
    
    // MARK: - Outlets
    
    private lazy var label: UILabel = {
        let label = UILabel()
        label.textColor = self.config.placeholderTextColor
        label.text = self.config.placeholderTextForRanges
        label.font = self.config.textFont
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var clearButton: UIButton = {
        let button = UIButton(type: .system)
        button.addTarget(self, action: #selector(CurrentValueView.clear), for: .touchUpInside)
        button.setImage(self.config.clearButtonImage, for: .normal)
        button.tintColor = self.config.clearButtonTintColor
        button.alpha = 0
        button.isUserInteractionEnabled = false
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    /// Small title above the value in summary mode (`showsDatePickers == false`).
    private lazy var captionLabel: UILabel = {
        let label = UILabel()
        label.text = self.config.captionText
        label.font = self.config.captionFont
        label.textColor = self.config.captionColor
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    /// Secondary text next to the value in summary mode, e.g. the number of days.
    private lazy var detailLabel: UILabel = {
        let label = UILabel()
        label.font = self.config.detailFont
        label.textColor = self.config.detailColor
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    /// Shows or hides the date fields under the one-line range in summary mode.
    private lazy var editButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(self.config.editButtonImage, for: .normal)
        button.tintColor = self.config.captionColor
        button.accessibilityLabel = self.config.editButtonAccessibilityLabel
        button.addTarget(self, action: #selector(CurrentValueView.toggleDatePickers), for: .touchUpInside)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private lazy var summaryHeaderView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    /// The same two date fields as in the default mode, folded under the range until asked for.
    private lazy var datePickersRow: UIStackView = {
        // Compact date pickers keep their own width; center each one in its half.
        let halves = [self.datePickerFirst, self.datePickerSecond].map { picker -> UIView in
            let half = UIView()
            half.addSubview(picker)
            NSLayoutConstraint.activate([
                picker.centerXAnchor.constraint(equalTo: half.centerXAnchor),
                picker.leadingAnchor.constraint(greaterThanOrEqualTo: half.leadingAnchor),
                picker.topAnchor.constraint(equalTo: half.topAnchor),
                picker.bottomAnchor.constraint(equalTo: half.bottomAnchor)
            ])
            return half
        }
        let stack = UIStackView(arrangedSubviews: halves)
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = self.config.summarySpacing * 2
        stack.isHidden = true
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private lazy var summaryStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [self.summaryHeaderView, self.datePickersRow])
        stack.axis = .vertical
        stack.spacing = self.config.summarySpacing * 3
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private var hasEditButton: Bool {
        self.config.editButtonImage != nil
    }

    private var isSummaryMode: Bool {
        !self.config.showsDatePickers && Value.mode == .range
    }

    private lazy var containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    //MARK: UPDATE UI
    

    var fromDate = Date()
    var toDate = Date()
    var completion: ((_ value: Value?) -> ())?
    var fastisRange: Value?
    var setMaximumDateForPicker = false
    
    
    public func updateMaximumDate(for picker: Bool) {
        setMaximumDateForPicker = picker
        updateDatePickersMaximumDate()
    }

    private func updateDatePickersMaximumDate() {
        let maximumDate = setMaximumDateForPicker ? Date() : nil
        datePickerFirst.maximumDate = maximumDate
        datePickerSecond.maximumDate = maximumDate
    }

    private lazy var datePickerFirst: UIDatePicker = {
        let picker = UIDatePicker()
        picker.tintColor = self.config.datePickerTintColor
        picker.addTarget(self, action: #selector(datePickerValueChangedFirst(_:)), for: .valueChanged)
        picker.datePickerMode = .date
        picker.translatesAutoresizingMaskIntoConstraints = false
        return picker
    }()

    private lazy var datePickerSecond: UIDatePicker = {
        let picker = UIDatePicker()
        picker.tintColor = self.config.datePickerTintColor
        picker.addTarget(self, action: #selector(datePickerValueChanged(_:)), for: .valueChanged)
        picker.datePickerMode = .date
        picker.translatesAutoresizingMaskIntoConstraints = false
        return picker
    }()
    
    
    @objc private func datePickerValueChangedFirst(_ sender: UIDatePicker) {
        fromDate = sender.date
        updateRangeLabel() // Update the displayed date range and currentValue
    }

    @objc private func datePickerValueChanged(_ sender: UIDatePicker) {
        toDate = sender.date
        updateRangeLabel() // Update the displayed date range and currentValue
    }

    private func updateRangeLabel() {
        if fromDate <= toDate {
            let formattedFromDate = dateFormatter.string(from: fromDate)
            let formattedToDate = dateFormatter.string(from: toDate)
            label.text = "\(formattedFromDate) - \(formattedToDate)"
            
            // Update the currentValue to a FastisRange with the selected fromDate and toDate
            let newValue: FastisRange! = .from(fromDate.startOfDay(in: Calendar.current), to: toDate.endOfDay(in: Calendar.current))
            self.currentValue = newValue as? Value
            fastisRange = self.currentValue
            
            completion?(self.currentValue) // Notify completion handler
        } else {
            // The end is before the start: say so instead of the range and its length.
            label.text = self.config.invalidRangeText
            label.textColor = self.config.invalidRangeTextColor ?? self.config.textColor
            detailLabel.text = nil
        }
    }
    
    func updateDatePickersWithSelectedRange(dateFastis: FastisRange) {
        // Keep the stored bounds in sync with the pickers: changing only one picker
        // must not pair it with a stale (today's) date for the other bound.
        fromDate = dateFastis.fromDate
        toDate = dateFastis.toDate
        datePickerFirst.date = dateFastis.fromDate
        datePickerSecond.date = dateFastis.toDate
    }
    
    
//    @objc private func datePickerValueChanged(_ sender: UIDatePicker) {
//        toDate = sender.date
//        print("ToDate = \(toDate)")
//        updateRangeLabel()
//    }
//
//
//    private func updateRangeLabel() {
//        if fromDate <= toDate {
//            let formattedFromDate = dateFormatter.string(from: fromDate)
//            let formattedToDate = dateFormatter.string(from: toDate)
//            label.text = "\(formattedFromDate) - \(formattedToDate)"
//            let newValue: FastisRange! = .from(fromDate.startOfDay(in: Calendar.current), to: toDate.endOfDay(in: Calendar.current))
//            self.currentValue = newValue as? Value
//            fastisRange = self.currentValue
//            completion?(self.currentValue)
//        } else {
//            label.text = "Invalid Range"
//        }
//    }
    

    
    
    // MARK: - Variables
    
    private let config: FastisConfig.CurrentValueView
    
    /// Clear button tap handler
    internal var onClear: (() -> Void)?
    
    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = self.config.locale
        formatter.dateFormat = self.config.format
        return formatter
    }()
    
    internal var currentValue: Value? {
        didSet {
            self.updateStateForCurrentValue()
        }
    }
    
    // MARK: - Lifecycle
    
    internal init(config: FastisConfig.CurrentValueView) {
        self.config = config
        super.init(frame: .zero)
        self.configureUI()
        self.configureSubviews()
        self.configureConstraints()
        self.updateStateForCurrentValue()
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Configuration
    
    private func configureUI() {
        self.backgroundColor = .clear
    }
    
    private func configureSubviews() {
        if self.isSummaryMode {
            self.summaryHeaderView.addSubview(self.captionLabel)
            self.summaryHeaderView.addSubview(self.label)
            self.summaryHeaderView.addSubview(self.detailLabel)
            if self.hasEditButton {
                self.summaryHeaderView.addSubview(self.editButton)
            }
            self.addSubview(self.summaryStack)
            return
        }
        self.containerView.addSubview(self.label)
        self.containerView.addSubview(self.clearButton)
        self.addSubview(self.containerView)
        self.addSubview(self.datePickerFirst)
        self.addSubview(self.datePickerSecond)
    }
    
    private func configureSummaryConstraints() {
        let insets = self.config.insets
        let spacing = self.config.summarySpacing
        let header = self.summaryHeaderView
        self.label.adjustsFontSizeToFitWidth = true
        self.label.minimumScaleFactor = self.config.summaryMinimumScaleFactor
        self.label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        // Right edge of the range line: the edit button when there is one, else the view.
        let trailingAnchor = self.hasEditButton ? self.editButton.leadingAnchor : header.trailingAnchor
        let trailingGap = self.hasEditButton ? spacing * 2 : 0

        NSLayoutConstraint.activate([
            self.summaryStack.topAnchor.constraint(equalTo: self.topAnchor, constant: insets.top),
            self.summaryStack.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: insets.left),
            self.summaryStack.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -insets.right),
            self.summaryStack.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -insets.bottom),

            self.captionLabel.topAnchor.constraint(equalTo: header.topAnchor),
            self.captionLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            self.captionLabel.trailingAnchor.constraint(lessThanOrEqualTo: header.trailingAnchor),

            self.label.topAnchor.constraint(equalTo: self.captionLabel.bottomAnchor, constant: spacing),
            self.label.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            self.label.bottomAnchor.constraint(equalTo: header.bottomAnchor),

            self.detailLabel.firstBaselineAnchor.constraint(equalTo: self.label.firstBaselineAnchor),
            self.detailLabel.leadingAnchor.constraint(greaterThanOrEqualTo: self.label.trailingAnchor, constant: spacing * 2),
            self.detailLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -trailingGap)
        ])
        if self.hasEditButton {
            NSLayoutConstraint.activate([
                self.editButton.centerYAnchor.constraint(equalTo: self.label.centerYAnchor),
                self.editButton.trailingAnchor.constraint(equalTo: header.trailingAnchor)
            ])
        }
    }

    @objc
    private func toggleDatePickers() {
        let show = self.datePickersRow.isHidden
        self.editButton.setImage(show ? self.config.editButtonActiveImage : self.config.editButtonImage, for: .normal)
        // Animate the whole screen: the calendar below moves with this view's height.
        let root = self.window ?? self.superview
        UIView.animate(withDuration: 0.25) {
            self.datePickersRow.isHidden = !show
            self.datePickersRow.alpha = show ? 1 : 0
            root?.layoutIfNeeded()
        }
    }

    private func configureConstraints() {
        if self.isSummaryMode {
            self.configureSummaryConstraints()
            return
        }
        NSLayoutConstraint.activate([
            self.clearButton.rightAnchor.constraint(equalTo: self.containerView.rightAnchor),
            self.clearButton.topAnchor.constraint(equalTo: self.containerView.topAnchor),
            self.clearButton.bottomAnchor.constraint(equalTo: self.containerView.bottomAnchor),
            self.clearButton.centerYAnchor.constraint(equalTo: self.containerView.centerYAnchor)
        ])
        NSLayoutConstraint.activate([
            self.label.topAnchor.constraint(equalTo: self.topAnchor, constant: self.config.insets.top),
            self.label.bottomAnchor.constraint(equalTo: self.containerView.topAnchor, constant: -8), // Add a gap between label and container
            self.label.centerXAnchor.constraint(equalTo: self.centerXAnchor),
        ])
        NSLayoutConstraint.activate([
            self.containerView.topAnchor.constraint(equalTo: self.label.bottomAnchor, constant: 8), // Add a gap between label and container
            self.containerView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: self.config.insets.left),
            self.containerView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -self.config.insets.right),
            self.containerView.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -self.config.insets.bottom)
        ])
        
        NSLayoutConstraint.activate([
            self.datePickerFirst.topAnchor.constraint(equalTo: self.containerView.topAnchor),
            self.datePickerFirst.leftAnchor.constraint(equalTo: self.containerView.leftAnchor),
            self.datePickerFirst.bottomAnchor.constraint(equalTo: self.containerView.bottomAnchor),
            self.datePickerFirst.widthAnchor.constraint(equalTo: self.datePickerSecond.widthAnchor), // Make both pickers equal width
            self.datePickerFirst.trailingAnchor.constraint(equalTo: self.datePickerSecond.leadingAnchor, constant: -30), // Add a gap between pickers
        ])
        
        NSLayoutConstraint.activate([
            self.datePickerSecond.topAnchor.constraint(equalTo: self.containerView.topAnchor),
            self.datePickerSecond.rightAnchor.constraint(equalTo: self.containerView.rightAnchor,constant: -30),
            self.datePickerSecond.bottomAnchor.constraint(equalTo: self.containerView.bottomAnchor),
        ])
    }

    private func updateStateForCurrentValue() {
        if let value = self.currentValue as? Date {
            self.label.text = self.dateFormatter.string(from: value)
            self.label.textColor = self.config.textColor
            self.clearButton.alpha = 1
            self.clearButton.isUserInteractionEnabled = true

        } else if let value = self.currentValue as? FastisRange {

            self.label.textColor = self.config.textColor
            self.clearButton.alpha = 1
            self.clearButton.isUserInteractionEnabled = true

            if let rangeText = self.config.rangeTextFormatter?(value) {
                self.label.text = rangeText
            } else if value.onSameDay {
                self.label.text = self.dateFormatter.string(from: value.fromDate)
            } else {
                self.label.text = self.dateFormatter.string(from: value.fromDate) + " – " + self.dateFormatter.string(from: value.toDate)
            }
            self.detailLabel.text = self.config.detailTextFormatter?(value)

        } else {

            self.label.textColor = self.config.placeholderTextColor
            self.detailLabel.text = nil
            self.clearButton.alpha = 0
            self.clearButton.isUserInteractionEnabled = false

            switch Value.mode {
            case .range:
                self.label.text = self.config.placeholderTextForRanges

            case .single:
                self.label.text = self.config.placeholderTextForSingle

            }

        }
    }
    
    // MARK: - Actions
    
    @objc
    private func clear() {
        self.onClear?()
    }
    
}

public extension FastisConfig {
    
    /**
     Current value view appearance (clear button, date format, etc.)
     
     Configurable in FastisConfig.``FastisConfig/currentValueView-swift.property`` property
     */
    struct CurrentValueView {
        
        /**
         Placeholder text in .range mode
         
         Default value — `"Select date range"`
         */
        public var placeholderTextForRanges = "Виберiть перiод"
        
        /**
         Placeholder text in .single mode
         
         Default value — `"Select date"`
         */
        public var placeholderTextForSingle = "Select date"
        
        /**
         Color of the placeholder for value label
         
         Default value — `.tertiaryLabel`
         */
        public var placeholderTextColor: UIColor = .tertiaryLabel
        
        /**
         Color of the value label
         
         Default value — `.label`
         */
        public var textColor: UIColor = .label
        
        /**
         Font of the value label
         
         Default value — `.systemFont(ofSize: 17, weight: .regular)`
         */
        public var textFont: UIFont = .systemFont(ofSize: 17, weight: .regular)
        
        /**
         Clear button image
         
         Default value — `UIImage(systemName: "xmark.circle")`
         */
        public var clearButtonImage: UIImage? = UIImage(systemName: "xmark.circle")
        
        /**
         Clear button tint color
         
         Default value — `.systemGray3`
         */
        public var clearButtonTintColor: UIColor = .systemGray3
        
        /**
         Insets of value view
         
         Default value — `UIEdgeInsets(top: 24, left: 0, bottom: 24, right: 0)`
         */
        public var insets = UIEdgeInsets(top: 24, left: 0, bottom: 24, right: 0)
        
        /**
         Shows the two date fields for manual input. When `false` (range mode only),
         the view shows `captionText`, the selected range as one line and `detailTextFormatter`'s text;
         dates are then picked in the calendar.

         Default value — `true`
         */
        public var showsDatePickers = true

        /// Title above the range in summary mode. Default value — `nil`
        public var captionText: String?

        /// Default value — `.systemFont(ofSize: 13, weight: .semibold)`
        public var captionFont: UIFont = .systemFont(ofSize: 13, weight: .semibold)

        /// Default value — `.secondaryLabel`
        public var captionColor: UIColor = .secondaryLabel

        /// Text of a selected range; `nil` keeps the built-in "from – to" with `format`. Default value — `nil`
        public var rangeTextFormatter: ((FastisRange) -> String)?

        /// Secondary text next to the range in summary mode, e.g. the number of days. Default value — `nil`
        public var detailTextFormatter: ((FastisRange) -> String?)?

        /// Default value — `.systemFont(ofSize: 13)`
        public var detailFont: UIFont = .systemFont(ofSize: 13)

        /// Default value — `.secondaryLabel`
        public var detailColor: UIColor = .secondaryLabel

        /**
         Icon of the button that shows the date fields under the range in summary mode;
         `nil` hides the button.

         Default value — `UIImage(systemName: "pencil")`
         */
        public var editButtonImage: UIImage? = UIImage(systemName: "pencil")

        /// Icon of that button while the date fields are shown. Default value — `UIImage(systemName: "calendar")`
        public var editButtonActiveImage: UIImage? = UIImage(systemName: "calendar")

        /// Default value — `"Enter dates"`
        public var editButtonAccessibilityLabel = "Enter dates"

        /**
         Tint of the date fields and their pop-up calendar: the selected day, today and the
         month arrow; `nil` keeps the system tint.

         Default value — `nil`
         */
        public var datePickerTintColor: UIColor?

        /// Shown when the end date picked in the date fields is before the start. Default value — `"Invalid Range"`
        public var invalidRangeText = "Invalid Range"

        /// Color of `invalidRangeText`; `nil` uses `textColor`. Default value — `nil`
        public var invalidRangeTextColor: UIColor?

        /// Vertical gap between caption and range in summary mode. Default value — `4`
        public var summarySpacing: CGFloat = 4

        /// How far a long range may shrink to fit one line in summary mode. Default value — `0.6`
        public var summaryMinimumScaleFactor: CGFloat = 0.6

        /**
         Format of current value
         
         Default value — `"d MMMM"`
         */
        public var format = "d MMMM"
        
        /**
         Locale of formatter
         
         Default value — `Locale.autoupdatingCurrent`
         */
        public var locale: Locale = .autoupdatingCurrent
    }
}
