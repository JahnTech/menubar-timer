/// Tells the user that timers have ended.
protocol FinishAlert: AnyObject {
    func update(isVisible: Bool, isRinging: Bool)
}
