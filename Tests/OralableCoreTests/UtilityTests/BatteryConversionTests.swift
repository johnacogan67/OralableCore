//
//  BatteryConversionTests.swift
//  OralableCoreTests
//
//  LP270829 user gauge: 3300 mV = 0%, 4200 mV = 100%.
//  Chemistry logs stay 3000–4350 mV.
//

import XCTest
@testable import OralableCore

final class BatteryConversionTests: XCTestCase {

    // MARK: - Voltage Constants Tests

    func testVoltageConstants() {
        XCTAssertEqual(BatteryConversion.voltageMax, 4200)
        XCTAssertEqual(BatteryConversion.voltageMin, 3300)
        XCTAssertEqual(BatteryConversion.voltageLowWarning, 3480)
        XCTAssertEqual(BatteryConversion.voltageCritical, 3300)
        XCTAssertEqual(BatteryConversion.chemistryVoltageMax, 4350)
    }

    func testVoltageConstantsRelationship() {
        XCTAssertGreaterThan(BatteryConversion.voltageMax, BatteryConversion.voltageLowWarning)
        XCTAssertGreaterThanOrEqual(BatteryConversion.voltageLowWarning, BatteryConversion.voltageCritical)
        XCTAssertGreaterThanOrEqual(BatteryConversion.voltageCritical, BatteryConversion.voltageMin)
    }

    // MARK: - Voltage to Percentage Conversion Tests

    func testVoltageToPercentageFullCharge() {
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 4200), 100.0)
    }

    func testVoltageToPercentageAboveMax() {
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 4500), 100.0)
    }

    func testVoltageToPercentageEmpty() {
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 3300), 0.0)
    }

    func testVoltageToPercentageBelowMin() {
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 3000), 0.0)
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 2500), 0.0)
    }

    func testVoltageToPercentageMidRange() {
        // (3750 - 3300) * 100 / 900 = 50
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 3750), 50.0, accuracy: 0.5)
        // 75%: 3300 + 0.75*900 = 3975
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 3975), 75.0, accuracy: 0.5)
        XCTAssertEqual(BatteryConversion.voltageToPercentage(millivolts: 3300), 0.0, accuracy: 0.1)
    }

    func testVoltageToPercentageMonotonicity() {
        var previousPercentage = 0.0
        for voltage: Int32 in stride(from: 3300, through: 4200, by: 50) {
            let percentage = BatteryConversion.voltageToPercentage(millivolts: voltage)
            XCTAssertGreaterThanOrEqual(percentage, previousPercentage,
                "Voltage \(voltage)mV should have >= percentage than lower voltages")
            previousPercentage = percentage
        }
    }

    // MARK: - Integer Percentage Tests

    func testVoltageToPercentageInt() {
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 4200), 100)
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 3300), 0)
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 3750), 50)
        // 16 Nov 2026 phone log: 4048 mV was 59% on the old 3.61–4.35 V line.
        // Firmware integer map: (4048 - 3300) * 100 / 900 = 83.
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 4048), 83)
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 4199), 99)
    }

    // MARK: - Linear Percentage Tests

    func testLinearPercentageFullCharge() {
        XCTAssertEqual(BatteryConversion.linearPercentage(millivolts: 4200), 100.0)
    }

    func testLinearPercentageEmpty() {
        XCTAssertEqual(BatteryConversion.linearPercentage(millivolts: 3300), 0.0)
    }

    func testLinearPercentageMidRange() {
        XCTAssertEqual(BatteryConversion.linearPercentage(millivolts: 3750), 50.0, accuracy: 0.1)
    }

    func testLinearPercentageClamping() {
        XCTAssertEqual(BatteryConversion.linearPercentage(millivolts: 5000), 100.0)
        XCTAssertEqual(BatteryConversion.linearPercentage(millivolts: 2000), 0.0)
    }

    func testVoltageToPercentageMatchesLinear() {
        for voltage: Int32 in stride(from: 3300, through: 4200, by: 100) {
            let curve = BatteryConversion.voltageToPercentage(millivolts: voltage)
            let linear = BatteryConversion.linearPercentage(millivolts: voltage)
            XCTAssertEqual(curve, linear, accuracy: 0.01)
        }
    }

    // MARK: - Battery Status Tests

    func testBatteryStatusFromPercentage() {
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 90), .excellent)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 80), .excellent)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 75), .good)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 50), .good)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 45), .medium)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 20), .medium)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 15), .low)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 10), .low)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 5), .critical)
        XCTAssertEqual(BatteryConversion.batteryStatus(percentage: 0), .critical)
    }

    func testBatteryStatusFromVoltage() {
        XCTAssertEqual(BatteryConversion.batteryStatus(millivolts: 4200), .excellent)
        XCTAssertEqual(BatteryConversion.batteryStatus(millivolts: 3975), .good)
        XCTAssertEqual(BatteryConversion.batteryStatus(millivolts: 3750), .good)
        // 10%: 3300 + 0.10*900 = 3390
        XCTAssertEqual(BatteryConversion.batteryStatus(millivolts: 3390), .low)
        XCTAssertEqual(BatteryConversion.batteryStatus(millivolts: 3300), .critical)
    }

    func testNeedsCharging() {
        XCTAssertTrue(BatteryConversion.needsCharging(percentage: 19))
        XCTAssertFalse(BatteryConversion.needsCharging(percentage: 20))
    }

    func testIsCritical() {
        XCTAssertTrue(BatteryConversion.isCritical(percentage: 9))
        XCTAssertFalse(BatteryConversion.isCritical(percentage: 10))
    }

    func testFormatVoltage() {
        XCTAssertEqual(BatteryConversion.formatVoltage(millivolts: 4200), "4.20V")
        XCTAssertEqual(BatteryConversion.formatVoltage(millivolts: 3300), "3.30V")
    }

    func testFormatPercentage() {
        XCTAssertEqual(BatteryConversion.formatPercentage(85), "85%")
    }

    func testChemistryPercentage() {
        XCTAssertEqual(BatteryConversion.chemistryPercentageInt(millivolts: 3000), 0)
        XCTAssertEqual(BatteryConversion.chemistryPercentageInt(millivolts: 4350), 100)
        // Mid chemistry: (3675 - 3000) * 100 / 1350 = 50
        XCTAssertEqual(BatteryConversion.chemistryPercentageInt(millivolts: 3675), 50)
        // Gauge empty still has chemistry headroom: (3300-3000)*100/1350 ≈ 22
        XCTAssertEqual(BatteryConversion.chemistryPercentageInt(millivolts: 3300), 22)
        XCTAssertEqual(BatteryConversion.voltageToPercentageInt(millivolts: 3300), 0)
        // 16 Nov phone log chemistry at 4048 mV was 78% on the 3.00–4.35 V span.
        XCTAssertEqual(BatteryConversion.chemistryPercentageInt(millivolts: 4048), 78)
    }
}
