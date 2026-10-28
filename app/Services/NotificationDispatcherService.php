<?php

namespace App\Services;

use App\Models\Budget;
use App\Models\FinancialGoal;
use App\Models\Transaction;
use App\Models\User;
use App\Models\UserNotification;
use Carbon\Carbon;
use Illuminate\Support\Facades\Log;

class NotificationDispatcherService
{
    public function __construct(
        protected FcmService $fcmService
    ) {}

    /**
     * Send in-app and push notification to user according to their preferences.
     */
    public function sendToUser(
        User $user,
        string $type,
        string $title,
        string $body,
        array $data = []
    ): ?UserNotification {
        $prefs = $user->getNotificationPreferences();

        // Check if user has enabled this notification channel
        $isAllowed = match ($type) {
            'budget_warning', 'budget_exceeded' => $prefs->budget_alerts,
            'loan_payment_due' => $prefs->loan_reminders,
            'debt_due_soon', 'debt_overdue' => $prefs->debt_reminders,
            'goal_reached' => $prefs->goal_milestones,
            'monthly_summary' => $prefs->monthly_reports,
            'recurring_due' => $prefs->recurring_reminders,
            default => true,
        };

        if (! $isAllowed) {
            Log::info("User {$user->id} has disabled notification type '{$type}'");

            return null;
        }

        // Store notification in database
        $notification = UserNotification::create([
            'user_id' => $user->id,
            'type' => $type,
            'title' => $title,
            'body' => $body,
            'data' => $data,
            'is_read' => false,
        ]);

        // Send push to all user device tokens
        $tokens = $user->deviceTokens()->pluck('token')->toArray();
        if (! empty($tokens)) {
            $this->fcmService->sendToTokens($tokens, $title, $body, array_merge($data, [
                'notification_id' => $notification->id,
                'type' => $type,
            ]));
        }

        return $notification;
    }

    /**
     * Check budget limits when an expense transaction is added or updated.
     */
    public function checkBudgetLimits(Transaction $transaction): void
    {
        if ($transaction->type !== 'expense') {
            return;
        }

        $account = $transaction->account;
        if (! $account) {
            return;
        }

        $user = $account->user;
        if (! $user) {
            return;
        }

        $txDate = Carbon::parse($transaction->transaction_date);

        // Find budgets for user that encompass this transaction date and matching category (or all categories)
        $budgets = Budget::where('user_id', $user->id)
            ->where('start_date', '<=', $txDate->toDateString())
            ->where('end_date', '>=', $txDate->toDateString())
            ->where(function ($q) use ($transaction) {
                $q->whereNull('category_id');
                if ($transaction->category_id) {
                    $q->orWhere('category_id', $transaction->category_id);
                }
            })
            ->get();

        foreach ($budgets as $budget) {
            $spent = $budget->calculateSpent();
            $limit = (float) $budget->amount;

            if ($limit <= 0) {
                continue;
            }

            $percentage = ($spent / $limit) * 100;

            if ($percentage >= 100) {
                // Check if already notified for 100% this month for this budget
                $alreadySent = UserNotification::where('user_id', $user->id)
                    ->where('type', 'budget_exceeded')
                    ->where('data->budget_id', $budget->id)
                    ->where('created_at', '>=', $budget->start_date)
                    ->exists();

                if (! $alreadySent) {
                    $this->sendToUser(
                        $user,
                        'budget_exceeded',
                        'Лимит бюджета превышен!',
                        "По бюджету \"{$budget->name}\" израсходовано {$spent} из {$limit}. Лимит превышен на ".round($percentage - 100, 1).'%',
                        [
                            'entity_type' => 'budget',
                            'entity_id' => $budget->id,
                            'budget_id' => $budget->id,
                            'spent' => $spent,
                            'limit' => $limit,
                            'threshold' => 100,
                        ]
                    );
                }
            } elseif ($percentage >= 80) {
                // Check if already notified for 80% this month for this budget
                $alreadySent = UserNotification::where('user_id', $user->id)
                    ->whereIn('type', ['budget_warning', 'budget_exceeded'])
                    ->where('data->budget_id', $budget->id)
                    ->where('data->threshold', 80)
                    ->where('created_at', '>=', $budget->start_date)
                    ->exists();

                if (! $alreadySent) {
                    $this->sendToUser(
                        $user,
                        'budget_warning',
                        'Внимание: 80% бюджета израсходовано',
                        "По бюджету \"{$budget->name}\" израсходовано ".round($percentage, 1)."% ({$spent} из {$limit})",
                        [
                            'entity_type' => 'budget',
                            'entity_id' => $budget->id,
                            'budget_id' => $budget->id,
                            'spent' => $spent,
                            'limit' => $limit,
                            'threshold' => 80,
                        ]
                    );
                }
            } elseif ($percentage >= 50) {
                $alreadySent = UserNotification::where('user_id', $user->id)
                    ->where('type', 'budget_warning')
                    ->where('data->budget_id', $budget->id)
                    ->where('data->threshold', 50)
                    ->where('created_at', '>=', $budget->start_date)
                    ->exists();

                if (! $alreadySent) {
                    $this->sendToUser(
                        $user,
                        'budget_warning',
                        'Половина бюджета израсходована',
                        "По бюджету \"{$budget->name}\" израсходовано ".round($percentage, 1)."% ({$spent} из {$limit})",
                        [
                            'entity_type' => 'budget',
                            'entity_id' => $budget->id,
                            'budget_id' => $budget->id,
                            'spent' => $spent,
                            'limit' => $limit,
                            'threshold' => 50,
                        ]
                    );
                }
            }
        }
    }

    /**
     * Check if a financial goal has reached 100%.
     */
    public function checkGoalMilestone(FinancialGoal $goal): void
    {
        if ($goal->current_amount >= $goal->target_amount) {
            $user = $goal->user;
            if (! $user) {
                return;
            }

            // Check if already sent
            $alreadySent = UserNotification::where('user_id', $user->id)
                ->where('type', 'goal_reached')
                ->where('data->goal_id', $goal->id)
                ->exists();

            if (! $alreadySent) {
                $this->sendToUser(
                    $user,
                    'goal_reached',
                    'Поздравляем! Цель достигнута! 🎯',
                    "Финансовая цель \"{$goal->title}\" успешно накоплена: {$goal->current_amount} из {$goal->target_amount}",
                    [
                        'entity_type' => 'goal',
                        'entity_id' => $goal->id,
                        'goal_id' => $goal->id,
                        'amount' => (float) $goal->current_amount,
                    ]
                );
            }
        }
    }
}
