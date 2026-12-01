import UIKit

/// "Title ..... [value] unit" with an optional error underneath. Used inside a card.
final class ArcFormFieldRow: UIView {
    let textField = UITextField()

    private let titleLabel = UILabel()
    private let unitLabel = UILabel()
    private let errorLabel = UILabel()
    private let row = UIStackView()

    var unit: String? {
        didSet {
            unitLabel.text = unit
            unitLabel.isHidden = unit == nil
        }
    }

    var errorMessage: String? {
        didSet {
            errorLabel.text = errorMessage
            errorLabel.isHidden = errorMessage == nil
            textField.accessibilityHint = errorMessage
        }
    }

    init(title: String, placeholder: String, keyboard: UIKeyboardType) {
        super.init(frame: .zero)

        titleLabel.text = title
        titleLabel.font = ArcFont.text(.body)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.isAccessibilityElement = false

        textField.font = keyboard == .default ? ArcFont.text(.body) : ArcFont.digits(size: 17, relativeTo: .body)
        textField.textColor = ArcColor.textPrimary
        textField.tintColor = ArcColor.accent
        textField.keyboardType = keyboard
        textField.clearButtonMode = .whileEditing
        textField.adjustsFontForContentSizeCategory = true
        textField.accessibilityLabel = title
        textField.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: ArcColor.textTertiary]
        )
        if keyboard != .default {
            textField.inputAccessoryView = ArcKeyboardDoneBar(for: textField)
        }

        unitLabel.font = ArcFont.text(.body)
        unitLabel.textColor = ArcColor.textSecondary
        unitLabel.isHidden = true
        unitLabel.isAccessibilityElement = false
        unitLabel.setContentHuggingPriority(.required, for: .horizontal)
        unitLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        errorLabel.font = ArcFont.text(.footnote, weight: .medium)
        errorLabel.textColor = ArcColor.error
        errorLabel.isHidden = true
        errorLabel.isAccessibilityElement = false

        for label in [titleLabel, unitLabel, errorLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        row.addArrangedSubview(titleLabel)
        row.addArrangedSubview(textField)
        row.addArrangedSubview(unitLabel)
        row.spacing = ArcSpacing.s
        row.setCustomSpacing(ArcSpacing.m, after: titleLabel)

        let stack = UIStackView(arrangedSubviews: [row, errorLabel])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.xs
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: ArcSpacing.s + 2, leading: 0, bottom: ArcSpacing.s + 2, trailing: 0)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            textField.heightAnchor.constraint(greaterThanOrEqualToConstant: 28)
        ])

        updateAxis()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: ArcFormFieldRow, _: UITraitCollection) in
            view.updateAxis()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setText(_ text: String) {
        guard textField.text != text else { return }
        textField.text = text
    }

    // At accessibility sizes the title takes its own line so the value keeps the full width.
    private func updateAxis() {
        let isLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        row.axis = isLarge ? .vertical : .horizontal
        row.alignment = isLarge ? .fill : .center
        textField.textAlignment = isLarge ? .natural : .right
        titleLabel.setContentHuggingPriority(isLarge ? .defaultLow : .required, for: .horizontal)
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
    }
}
