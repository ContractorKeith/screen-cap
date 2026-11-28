struct StepGauge {
    private var samples: [Double] = []

    var scale: Double? {
        guard !samples.isEmpty else { return nil }
        return samples.sorted()[samples.count / 2]
    }

    private static func steps(posted: Int, unit: Int?) -> (count: Int, unit: Int) {
        let unit = unit.map { max(1, min($0, posted)) } ?? posted
        return (max(1, Int((Double(posted) / Double(unit)).rounded())), unit)
    }

    func predictedOffsets(posted: Int?, unit: Int?) -> [Int] {
        guard let scale, let posted, posted > 0 else { return [] }
        let steps = Self.steps(posted: posted, unit: unit)
        return (1...steps.count).reversed().map { Int((scale * Double($0 * steps.unit)).rounded()) }
    }

    mutating func measure(offset: Int, posted: Int?, unit: Int?) {
        guard let posted, posted > 0, offset > 0 else { return }
        let steps = Self.steps(posted: posted, unit: unit)
        let taken = scale.map { scale in
            min(steps.count, max(1, Int((Double(offset) / (scale * Double(steps.unit))).rounded())))
        } ?? steps.count
        samples.append(Double(offset) / Double(taken * steps.unit))
    }
}
