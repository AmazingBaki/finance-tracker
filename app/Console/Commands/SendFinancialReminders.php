<?php

namespace App\Console\Commands;

use App\Models\Debt;
use App\Models\Loan;
use App\Models\Transaction;
use App\Models\User;
use App\Models\UserNotification;
use App\Services\NotificationDispatcherService;
use Carbon\Carbon;
use Illuminate\Console\Command;

class SendFinancialReminders extends Command
{
    protected $signature = 'finance:send-reminders {--monthly : Force monthly summary calculation}';

    protected $description = 'Scan upcoming loan payments, debt deadlines, and budget warnings and dispatch reminders';

    public function handle(NotificationDispatcherService $dispatcher): int
    {
        $this->info('Starting financial reminders check...');
        $today = Carbon::today('Asia/Bishkek');

        $users = User::all();
        $loanRemindersCount = 0;
        $debtRemindersCount = 0;
        $monthlyCount = 0;

        foreach ($users as $user) {
            $userTz = $user->timezone ?: 'Asia/Bishkek';
            $userNow = Carbon::now($userTz);

            // Quiet hours check: do not disturb between 22:00 and 08:00 user local time, unless in testing
            if (! app()->environment('testing') && ($userNow->hour < 8 || $userNow->hour >= 22)) {
                $this->info("Skipping user {$user->id} due to quiet hours ({$userNow->format('H:i')})");

                continue;
            }

            $today = $userNow->copy()->startOfDay();
            $prefs = $user->getNotificationPreferences();
            $daysBefore = $prefs->remind_days_before ?: 3;
            $targetWindow = $today->copy()->addDays($daysBefore);

            // 1. Check Loans
            if ($prefs->loan_reminders) {
                $loans = Loan::where('user_id', $user->id)
                    ->where('status', 'active')
                    ->with('currency')
                    ->get();

                foreach ($loans as $loan) {
                    $day = min(max(1, (int) $loan->payment_day), 28);
                    $candidateDate = Carbon::create($today->year, $today->month, $day, 0, 0, 0, 'Asia/Bishkek');
                    if ($candidateDate->lt($today)) {
                        $candidateDate->addMonth();
                    }
                    $nextDate = $candidateDate;

                    if ($nextDate->betweenIncluded($today, $targetWindow)) {
                        $diffDays = $today->diffInDays($nextDate, false);
                        $dueText = $diffDays == 0 ? 'сегодня' : "через {$diffDays} дн. ({$nextDate->format('d.m.Y')})";
                        $currencyCode = $loan->currency?->code ?? 'сом';

                        // Avoid spamming if sent today
                        $alreadySent = UserNotification::where('user_id', $user->id)
                            ->where('type', 'loan_payment_due')
                            ->where('data->loan_id', $loan->id)
                            ->whereDate('created_at', $today)
                            ->exists();

                        if (! $alreadySent) {
                            $dispatcher->sendToUser(
                                $user,
                                'loan_payment_due',
                                'Предстоящий платёж по кредиту',
                                "Платёж по кредиту \"{$loan->name}\" на сумму {$loan->monthly_payment} {$currencyCode} {$dueText}.",
                                [
                                    'entity_type' => 'loan',
                                    'entity_id' => $loan->id,
                                    'loan_id' => $loan->id,
                                    'amount' => (float) $loan->monthly_payment,
                                    'due_date' => $nextDate->toDateString(),
                                ]
                            );
                            $loanRemindersCount++;
                        }
                    }
                }
            }

            // 2. Check Debts
            if ($prefs->debt_reminders) {
                $debts = Debt::where('user_id', $user->id)
                    ->where('status', 'active')
                    ->whereNotNull('due_date')
                    ->with('currency')
                    ->get();

                foreach ($debts as $debt) {
                    $dueDate = Carbon::parse($debt->due_date);
                    $remaining = (float) $debt->amount - (float) $debt->paid_amount;
                    $currencyCode = $debt->currency?->code ?? 'сом';

                    if ($dueDate->isPast() && ! $dueDate->isToday()) {
                        // Overdue
                        $alreadySent = UserNotification::where('user_id', $user->id)
                            ->where('type', 'debt_overdue')
                            ->where('data->debt_id', $debt->id)
                            ->where('created_at', '>=', $today->copy()->subDays(3))
                            ->exists();

                        if (! $alreadySent) {
                            $typeText = $debt->type === 'they_owe' ? 'Вам должны вернуть долг' : 'Вам необходимо вернуть долг';
                            $dispatcher->sendToUser(
                                $user,
                                'debt_overdue',
                                'Просроченный долг!',
                                "{$typeText}: {$debt->person_name} на сумму {$remaining} {$currencyCode}. Срок истёк {$dueDate->format('d.m.Y')}.",
                                [
                                    'entity_type' => 'debt',
                                    'entity_id' => $debt->id,
                                    'debt_id' => $debt->id,
                                    'remaining' => (float) $remaining,
                                    'due_date' => $dueDate->toDateString(),
                                ]
                            );
                            $debtRemindersCount++;
                        }
                    } elseif ($dueDate->betweenIncluded($today, $targetWindow)) {
                        // Due soon
                        $alreadySent = UserNotification::where('user_id', $user->id)
                            ->where('type', 'debt_due_soon')
                            ->where('data->debt_id', $debt->id)
                            ->whereDate('created_at', $today)
                            ->exists();

                        if (! $alreadySent) {
                            $diff = $today->diffInDays($dueDate, false);
                            $dueText = $diff == 0 ? 'сегодня' : "через {$diff} дн.";
                            $typeText = $debt->type === 'they_owe' ? 'Срок возврата вам долга' : 'Срок вашего платежа по долгу';

                            $dispatcher->sendToUser(
                                $user,
                                'debt_due_soon',
                                'Приближается срок возврата долга',
                                "{$typeText}: {$debt->person_name} ({$remaining} {$currencyCode}) {$dueText} ({$dueDate->format('d.m.Y')}).",
                                [
                                    'entity_type' => 'debt',
                                    'entity_id' => $debt->id,
                                    'debt_id' => $debt->id,
                                    'remaining' => (float) $remaining,
                                    'due_date' => $dueDate->toDateString(),
                                ]
                            );
                            $debtRemindersCount++;
                        }
                    }
                }
            }

            // 3. Monthly Financial Summary (first day of month or --monthly flag)
            if ($prefs->monthly_reports && ($today->day === 1 || $this->option('monthly'))) {
                $prevMonth = $today->copy()->subMonth();
                $start = $prevMonth->copy()->startOfMonth()->toDateString();
                $end = $prevMonth->copy()->endOfMonth()->toDateString();

                $alreadySent = UserNotification::where('user_id', $user->id)
                    ->where('type', 'monthly_summary')
                    ->where('created_at', '>=', $today->copy()->startOfMonth())
                    ->exists();

                if (! $alreadySent) {
                    $accountIds = $user->accounts()->pluck('id');
                    $income = (float) Transaction::whereIn('account_id', $accountIds)
                        ->where('type', 'income')
                        ->whereBetween('transaction_date', [$start, $end])
                        ->sum('amount');

                    $expense = (float) Transaction::whereIn('account_id', $accountIds)
                        ->where('type', 'expense')
                        ->whereBetween('transaction_date', [$start, $end])
                        ->sum('amount');

                    $savings = $income - $expense;
                    $monthName = $prevMonth->translatedFormat('F Y');

                    $dispatcher->sendToUser(
                        $user,
                        'monthly_summary',
                        "Финансовый отчёт за {$monthName}",
                        "Доходы: {$income} сом, Расходы: {$expense} сом. Итог: ".($savings >= 0 ? "+{$savings}" : "{$savings}").' сом.',
                        [
                            'entity_type' => 'report',
                            'month' => $prevMonth->format('Y-m'),
                            'income' => $income,
                            'expense' => $expense,
                            'savings' => $savings,
                        ]
                    );
                    $monthlyCount++;
                }
            }
        }

        $this->info("Completed. Sent: {$loanRemindersCount} loan, {$debtRemindersCount} debt, {$monthlyCount} monthly summary reminders.");

        return 0;
    }
}
