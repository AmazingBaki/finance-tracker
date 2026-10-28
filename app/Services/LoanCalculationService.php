<?php

namespace App\Services;

use Carbon\Carbon;

class LoanCalculationService
{
    /**
     * Recalculate the future schedule after a partial early repayment.
     */
    public function recalculateAfterEarlyPayment(
        float $remainingPrincipal,
        float $interestRate,
        int $remainingMonths,
        string $paymentType,
        float $currentMonthlyPayment,
        string $paymentDate,
        int $paymentDay,
        string $earlyType
    ): array {
        $termMonths = max(1, $remainingMonths);

        if ($earlyType === 'reduce_term') {
            $termMonths = $this->calculateReducedTerm(
                $remainingPrincipal,
                $interestRate,
                $currentMonthlyPayment,
                $paymentType,
                $termMonths
            );
        }

        return $this->calculate(
            $remainingPrincipal,
            0,
            $interestRate,
            $termMonths,
            $paymentType,
            $paymentDate,
            $paymentDay
        );
    }

    /**
     * Calculate loan parameters and amortization schedule.
     */
    public function calculate(
        float $totalAmount,
        float $downPayment,
        float $interestRate,
        int $termMonths,
        string $paymentType = 'annuity',
        ?string $startDate = null,
        int $paymentDay = 1
    ): array {
        $principal = max(0, $totalAmount - $downPayment);
        $startDateObj = $startDate ? Carbon::parse($startDate) : Carbon::today();

        if ($principal <= 0 || $termMonths <= 0) {
            return [
                'total_amount' => round($totalAmount, 2),
                'down_payment' => round($downPayment, 2),
                'principal_amount' => 0.0,
                'interest_rate' => round($interestRate, 2),
                'term_months' => $termMonths,
                'payment_type' => $paymentType,
                'monthly_payment' => 0.0,
                'first_month_payment' => 0.0,
                'last_month_payment' => 0.0,
                'total_interest' => 0.0,
                'total_payout' => 0.0,
                'schedule' => [],
            ];
        }

        $monthlyRate = ($interestRate / 100) / 12;

        if ($paymentType === 'differentiated') {
            return $this->calculateDifferentiated($totalAmount, $downPayment, $principal, $interestRate, $monthlyRate, $termMonths, $startDateObj, $paymentDay);
        }

        return $this->calculateAnnuity($totalAmount, $downPayment, $principal, $interestRate, $monthlyRate, $termMonths, $startDateObj, $paymentDay);
    }

    private function calculateAnnuity(
        float $totalAmount,
        float $downPayment,
        float $principal,
        float $annualRate,
        float $monthlyRate,
        int $termMonths,
        Carbon $startDate,
        int $paymentDay
    ): array {
        if ($monthlyRate > 0) {
            $pow = pow(1 + $monthlyRate, $termMonths);
            $monthlyPayment = $principal * ($monthlyRate * $pow) / ($pow - 1);
        } else {
            $monthlyPayment = $principal / $termMonths;
        }

        $monthlyPayment = round($monthlyPayment, 2);

        $schedule = [];
        $remaining = $principal;
        $totalInterest = 0.0;

        for ($i = 1; $i <= $termMonths; $i++) {
            $payDate = $this->getPaymentDate($startDate, $i, $paymentDay);
            $interest = round($remaining * $monthlyRate, 2);

            if ($i === $termMonths) {
                // Last month: clear exact remaining principal
                $principalPart = round($remaining, 2);
                $payment = round($principalPart + $interest, 2);
                $remaining = 0.0;
            } else {
                $principalPart = round($monthlyPayment - $interest, 2);
                $remaining = round(max(0, $remaining - $principalPart), 2);
                $payment = $monthlyPayment;
            }

            $totalInterest += $interest;

            $schedule[] = [
                'month' => $i,
                'date' => $payDate->format('Y-m-d'),
                'payment' => $payment,
                'principal' => $principalPart,
                'interest' => $interest,
                'remaining_balance' => $remaining,
            ];
        }

        $totalInterest = round($totalInterest, 2);
        $totalPayout = round($principal + $totalInterest, 2);

        return [
            'total_amount' => round($totalAmount, 2),
            'down_payment' => round($downPayment, 2),
            'principal_amount' => round($principal, 2),
            'interest_rate' => round($annualRate, 2),
            'term_months' => $termMonths,
            'payment_type' => 'annuity',
            'monthly_payment' => $monthlyPayment,
            'first_month_payment' => $monthlyPayment,
            'last_month_payment' => $monthlyPayment,
            'total_interest' => $totalInterest,
            'total_payout' => $totalPayout,
            'schedule' => $schedule,
        ];
    }

    private function calculateDifferentiated(
        float $totalAmount,
        float $downPayment,
        float $principal,
        float $annualRate,
        float $monthlyRate,
        int $termMonths,
        Carbon $startDate,
        int $paymentDay
    ): array {
        $fixedPrincipal = round($principal / $termMonths, 2);
        $schedule = [];
        $remaining = $principal;
        $totalInterest = 0.0;
        $firstPayment = 0.0;
        $lastPayment = 0.0;

        for ($i = 1; $i <= $termMonths; $i++) {
            $payDate = $this->getPaymentDate($startDate, $i, $paymentDay);
            $interest = round($remaining * $monthlyRate, 2);

            if ($i === $termMonths) {
                $principalPart = round($remaining, 2);
            } else {
                $principalPart = $fixedPrincipal;
            }

            $payment = round($principalPart + $interest, 2);
            $remaining = round(max(0, $remaining - $principalPart), 2);
            $totalInterest += $interest;

            if ($i === 1) {
                $firstPayment = $payment;
            }
            if ($i === $termMonths) {
                $lastPayment = $payment;
            }

            $schedule[] = [
                'month' => $i,
                'date' => $payDate->format('Y-m-d'),
                'payment' => $payment,
                'principal' => $principalPart,
                'interest' => $interest,
                'remaining_balance' => $remaining,
            ];
        }

        $totalInterest = round($totalInterest, 2);
        $totalPayout = round($principal + $totalInterest, 2);

        return [
            'total_amount' => round($totalAmount, 2),
            'down_payment' => round($downPayment, 2),
            'principal_amount' => round($principal, 2),
            'interest_rate' => round($annualRate, 2),
            'term_months' => $termMonths,
            'payment_type' => 'differentiated',
            'monthly_payment' => $firstPayment, // first payment as headline
            'first_month_payment' => $firstPayment,
            'last_month_payment' => $lastPayment,
            'total_interest' => $totalInterest,
            'total_payout' => $totalPayout,
            'schedule' => $schedule,
        ];
    }

    private function getPaymentDate(Carbon $startDate, int $monthIndex, int $paymentDay): Carbon
    {
        $d = $startDate->copy()->addMonthsNoOverflow($monthIndex);
        $daysInMonth = $d->daysInMonth;
        $day = min($paymentDay, $daysInMonth);

        return $d->day($day);
    }

    private function calculateReducedTerm(
        float $remainingPrincipal,
        float $interestRate,
        float $currentMonthlyPayment,
        string $paymentType,
        int $maximumMonths
    ): int {
        if ($remainingPrincipal <= 0 || $currentMonthlyPayment <= 0) {
            return 1;
        }

        $monthlyRate = ($interestRate / 100) / 12;

        if ($paymentType === 'differentiated') {
            $principalPart = max(0.01, $currentMonthlyPayment - ($remainingPrincipal * $monthlyRate));

            return max(1, min($maximumMonths, (int) ceil($remainingPrincipal / $principalPart)));
        }

        if ($monthlyRate <= 0) {
            return max(1, min($maximumMonths, (int) ceil($remainingPrincipal / $currentMonthlyPayment)));
        }

        if ($currentMonthlyPayment <= ($remainingPrincipal * $monthlyRate)) {
            return $maximumMonths;
        }

        $months = (int) ceil(
            -log(1 - (($monthlyRate * $remainingPrincipal) / $currentMonthlyPayment))
            / log(1 + $monthlyRate)
        );

        return max(1, min($maximumMonths, $months));
    }
}
