import UIKit

/// The number pads have no return key; this bar gives them a way to close.
final class ArcKeyboardDoneBar: UIToolbar {
    init(for field: UITextField) {
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        sizeToFit()
        tintColor = ArcColor.accent
        items = [
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak field] _ in
                field?.resignFirstResponder()
            })
        ]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
