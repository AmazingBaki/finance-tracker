<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('loan_payments', function (Blueprint $table) {
            $table->decimal('scheduled_amount', 19, 4)->default(0)->after('interest_part');
        });

        DB::table('loan_payments')
            ->where('is_early', false)
            ->update(['scheduled_amount' => DB::raw('amount')]);

        $convertedPayments = DB::table('loan_payments')
            ->join('loans', 'loans.id', '=', 'loan_payments.loan_id')
            ->where('loan_payments.is_early', true)
            ->where('loan_payments.interest_part', '>', 0)
            ->select([
                'loan_payments.id',
                'loan_payments.amount',
                'loans.monthly_payment',
            ])
            ->get();

        foreach ($convertedPayments as $payment) {
            DB::table('loan_payments')
                ->where('id', $payment->id)
                ->update([
                    'scheduled_amount' => min(
                        (float) $payment->amount,
                        (float) $payment->monthly_payment
                    ),
                ]);
        }
    }

    public function down(): void
    {
        Schema::table('loan_payments', function (Blueprint $table) {
            $table->dropColumn('scheduled_amount');
        });
    }
};
