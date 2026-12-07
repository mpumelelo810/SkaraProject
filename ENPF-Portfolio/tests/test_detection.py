import unittest

from src.detect_compliance_risks import assess_row


class ComplianceDetectionTests(unittest.TestCase):
    def base_row(self):
        return {
            "expected_total_contribution": "1000.00",
            "declared_total_contribution": "1000.00",
            "total_paid": "1000.00",
            "expected_contributory_wages": "10000.00",
            "declared_contributory_wages": "10000.00",
            "expected_employee_count": "20",
            "prior_employee_count": "20",
            "due_date": "2026-02-21",
            "last_payment_date": "2026-02-18",
            "return_submitted_date": "2026-02-15",
            "registration_status": "ACTIVE",
            "return_submitted": "true",
            "as_of_date": "2026-03-10",
        }

    def test_compliant_period_is_low_risk(self):
        result = assess_row(self.base_row())
        self.assertEqual(result["risk_score"], 0)
        self.assertEqual(result["risk_tier"], "LOW")

    def test_missing_return_is_flagged(self):
        row = self.base_row()
        row["return_submitted"] = "false"
        result = assess_row(row)
        self.assertTrue(result["flag_missing_return"])
        self.assertGreaterEqual(result["risk_score"], 30)

    def test_payment_shortfall_is_flagged(self):
        row = self.base_row()
        row["total_paid"] = "500.00"
        result = assess_row(row)
        self.assertTrue(result["flag_payment_shortfall"])
        self.assertEqual(result["outstanding_amount"], 500.0)

    def test_late_payment_is_flagged(self):
        row = self.base_row()
        row["last_payment_date"] = "2026-03-01"
        self.assertTrue(assess_row(row)["flag_late_payment"])

    def test_headcount_drop_is_flagged(self):
        row = self.base_row()
        row["expected_employee_count"] = "10"
        self.assertTrue(assess_row(row)["flag_headcount_drop"])

    def test_payroll_spike_is_flagged(self):
        row = self.base_row()
        row["gross_payroll_total"] = "40000"
        row["prior_avg_gross_payroll"] = "10000"
        self.assertTrue(assess_row(row)["flag_payroll_spike"])

    def test_late_return_is_flagged(self):
        row = self.base_row()
        row["return_submitted_date"] = "2026-03-01"
        self.assertTrue(assess_row(row)["flag_late_return"])

    def test_pending_registration_is_flagged(self):
        row = self.base_row()
        row["registration_status"] = "PENDING"
        self.assertTrue(assess_row(row)["flag_registration_review"])


if __name__ == "__main__":
    unittest.main()
