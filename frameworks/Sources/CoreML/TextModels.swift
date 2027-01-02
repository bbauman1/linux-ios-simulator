import NaturalLanguage

extension NLModel {
    /// Apple keeps what is inside a text model to itself, so it gives no labels here.
    public convenience init(mlModel: MLModel) throws { self.init() }
}
