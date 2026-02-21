//
//  ContentView.swift
//  Addtion App
//
//  Created by Mantosh Kumar on 1/25/26.
//

import SwiftUI

enum Operation: String, CaseIterable {
    case addition = "Addition"
    case subtraction = "Subtraction"
    case multiplication = "Multiplication"
    case integration = "Integration"

    var symbol: String {
        switch self {
        case .addition: return "+"
        case .subtraction: return "−"
        case .multiplication: return "×"
        case .integration: return "∫"
        }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                AppIconView(size: 88)

                Text("Choose Operation")
                    .font(.title2.bold())

                List {
                    Section(header: Text("Operations")) {
                        ForEach(Operation.allCases, id: \.self) { op in
                            NavigationLink(op.rawValue) {
                                if op == .integration {
                                    IntegrateView()
                                } else {
                                    OperationView(operation: op)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
    }
}

struct OperationView: View {
    let operation: Operation

    @State private var numberCount: Int = 2
    @State private var numberStrings: [String] = ["", ""]
    @State private var result: String = ""

    private func binding(for index: Int) -> Binding<String> {
        Binding(
            get: { index < numberStrings.count ? numberStrings[index] : "" },
            set: { newValue in
                var copy = numberStrings
                if index < copy.count {
                    copy[index] = newValue
                    numberStrings = copy
                }
            }
        )
    }

    var body: some View {
        Form {
            Section(header: Text("Number of values")) {
                Stepper("\(numberCount) values", value: $numberCount, in: 2...10)
                    .onChange(of: numberCount) { _, newValue in
                        numberStrings = (0..<newValue).map { i in
                            i < numberStrings.count ? numberStrings[i] : ""
                        }
                    }
            }

            Section(header: Text("Values")) {
                ForEach(0..<numberCount, id: \.self) { i in
                    TextField("Value \(i + 1)", text: binding(for: i))
                        .keyboardType(.decimalPad)
                }
            }

            Section {
                Button("Calculate") { calculate() }
                    .frame(maxWidth: .infinity)

                if !result.isEmpty {
                    Text("Result: \(result)")
                        .font(.headline)
                }
            }
        }
        .navigationTitle(operation.rawValue)
    }

    private func calculate() {
        let values = numberStrings.map { Double($0.replacingOccurrences(of: ",", with: "")) ?? 0 }

        let total: Double
        switch operation {
        case .addition:
            total = values.reduce(0, +)
        case .subtraction:
            total = values.isEmpty ? 0 : values.dropFirst().reduce(values[0], -)
        case .multiplication:
            total = values.reduce(1, *)
        }

        result = total == floor(total) ? String(Int(total)) : String(total)
    }
}

// MARK: - Polynomial term: (coefficient, power)
private struct PolyTerm {
    let coef: Double
    let power: Int
}

private func parsePolynomial(_ input: String) -> [PolyTerm] {
    var s = input.lowercased().replacingOccurrences(of: " ", with: "")
    s = s.replacingOccurrences(of: "**", with: "^")
    s = s.replacingOccurrences(of: "xsquare", with: "x^2")
    s = s.replacingOccurrences(of: "xsquared", with: "x^2")
    s = s.replacingOccurrences(of: "xcube", with: "x^3")
    s = s.replacingOccurrences(of: "xcubed", with: "x^3")

    var terms: [PolyTerm] = []
    let segments = s.components(separatedBy: "+").map { $0.trimmingCharacters(in: .whitespace) }.filter { !$0.isEmpty }

    for seg in segments {
        let parts = seg.components(separatedBy: "-")
        if parts[0].isEmpty {
            for i in 1..<parts.count where !parts[i].isEmpty {
                if let t = parsePolyTerm(parts[i], negative: true) { terms.append(t) }
            }
        } else {
            if !parts[0].isEmpty, let t = parsePolyTerm(parts[0], negative: false) { terms.append(t) }
            for i in 1..<parts.count where !parts[i].isEmpty {
                if let t = parsePolyTerm(parts[i], negative: true) { terms.append(t) }
            }
        }
    }
    return terms
}

private func parsePolyTerm(_ s: String, negative: Bool) -> PolyTerm? {
    let q = s.trimmingCharacters(in: .whitespace)
    if q.isEmpty { return nil }
    var coef: Double
    var power: Int
    if q.contains("x^") {
        let arr = q.components(separatedBy: "x^")
        guard arr.count >= 2 else { return nil }
        let before = arr[0]
        let after = arr[1]
        coef = before.isEmpty ? 1 : (Double(before) ?? 1)
        power = Int(after) ?? 0
    } else if q.contains("x") {
        let arr = q.components(separatedBy: "x")
        coef = (arr.first.flatMap { $0.isEmpty ? 1 : Double($0) }) ?? 1
        power = 1
    } else {
        coef = Double(q) ?? 0
        power = 0
    }
    if negative { coef = -coef }
    return PolyTerm(coef: coef, power: power)
}

private func integratePolynomial(terms: [PolyTerm]) -> [PolyTerm] {
    terms.compactMap { t in
        guard t.power >= 0 else { return nil }
        let newPower = t.power + 1
        let newCoef = t.coef / Double(newPower)
        return PolyTerm(coef: newCoef, power: newPower)
    }
}

private func formatAntiderivative(terms: [PolyTerm]) -> String {
    let parts = terms.filter { $0.coef != 0 }.map { formatPolyTerm($0) }
    if parts.isEmpty { return "0" }
    return parts.joined(separator: " + ").replacingOccurrences(of: " + -", with: " - ") + " + C"
}

private func formatPolyTerm(_ t: PolyTerm) -> String {
    let c = t.coef
    let p = t.power
    if c == 0 { return "" }
    if p == 0 { return "\(formatCoef(c))" }
    let xp = p == 1 ? "x" : "x^\(p)"
    // Check if c = n/p (fraction with denominator p), e.g. 1/3 for x^3/3
    if p >= 1 && abs(c * Double(p) - round(c * Double(p))) < 0.001 {
        let n = Int(round(c * Double(p)))
        if n == 1 { return "\(xp)/\(p)" }
        if n == -1 { return "-\(xp)/\(p)" }
        return "\(n)\(xp)/\(p)"
    }
    if abs(c - round(c)) < 0.001 {
        let n = Int(round(c))
        if n == 1 { return xp }
        if n == -1 { return "-\(xp)" }
        return "\(n)\(xp)"
    }
    return "\(String(format: "%.2f", c))\(xp)"
}

private func formatCoef(_ c: Double) -> String {
    if c == floor(c) { return "\(Int(c))" }
    return String(format: "%.2f", c)
}

private func evaluatePolynomial(terms: [PolyTerm], at x: Double) -> Double {
    terms.reduce(0) { sum, t in sum + t.coef * pow(x, Double(t.power)) }
}

struct IntegrateView: View {
    @State private var functionInput = ""
    @State private var lowerLimit = ""
    @State private var upperLimit = ""
    @State private var antiderivativeText = ""
    @State private var definiteValue = ""

    var body: some View {
        Form {
            Section(header: Text("Function (polynomial in x)")) {
                TextField("e.g. x^2, x square, 2x+1, x^3−3x", text: $functionInput)
                    .autocapitalization(.none)
            }
            Section(header: Text("Limits")) {
                TextField("Lower limit", text: $lowerLimit)
                    .keyboardType(.decimalPad)
                TextField("Upper limit", text: $upperLimit)
                    .keyboardType(.decimalPad)
            }
            Section {
                Button("Integrate") { doIntegrate() }
                    .frame(maxWidth: .infinity)
                if !antiderivativeText.isEmpty {
                    Text("Antiderivative: \(antiderivativeText)")
                        .font(.subheadline)
                }
                if !definiteValue.isEmpty {
                    Text("Definite integral: \(definiteValue)")
                        .font(.headline)
                }
            }
        }
        .navigationTitle("Integration")
    }

    private func doIntegrate() {
        antiderivativeText = ""
        definiteValue = ""
        let f = functionInput.trimmingCharacters(in: .whitespace)
        guard !f.isEmpty else { return }
        let terms = parsePolynomial(f)
        guard !terms.isEmpty else {
            antiderivativeText = "(could not parse function)"
            return
        }
        let anti = integratePolynomial(terms: terms)
        antiderivativeText = formatAntiderivative(terms: anti)

        let low = Double(lowerLimit.replacingOccurrences(of: ",", with: "")) ?? 0
        let high = Double(upperLimit.replacingOccurrences(of: ",", with: "")) ?? 0
        let vHigh = evaluatePolynomial(terms: anti, at: high)
        let vLow = evaluatePolynomial(terms: anti, at: low)
        let def = vHigh - vLow
        definiteValue = def == floor(def) ? String(Int(def)) : String(format: "%.4f", def)
    }
}

struct AppIconView: View {
    var size: CGFloat = 88

    private var gradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.2, green: 0.7, blue: 0.8),
                Color(red: 0.2, green: 0.5, blue: 0.9)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var plusStroke: CGFloat { size * 0.07 }
    private var plusHalfBar: CGFloat { size * 0.205 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.12)
                .fill(gradient)
                .frame(width: size, height: size)

            Rectangle()
                .fill(.white)
                .frame(width: plusStroke, height: plusHalfBar * 2)
            Rectangle()
                .fill(.white)
                .frame(width: plusHalfBar * 2, height: plusStroke)
        }
        .frame(width: size, height: size)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
