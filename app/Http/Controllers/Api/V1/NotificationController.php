<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\UserNotification;
use App\Services\NotificationDispatcherService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function __construct(
        protected NotificationDispatcherService $dispatcher
    ) {}

    /**
     * List user notifications with unread count.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $unreadOnly = $request->boolean('unread_only');

        $query = UserNotification::where('user_id', $user->id)
            ->when($unreadOnly, fn ($q) => $q->where('is_read', false))
            ->latest();

        $notifications = $query->paginate($request->integer('per_page', 20));
        $unreadCount = UserNotification::where('user_id', $user->id)->where('is_read', false)->count();

        return response()->json([
            'unread_count' => $unreadCount,
            'data' => $notifications->items(),
            'meta' => [
                'current_page' => $notifications->currentPage(),
                'last_page' => $notifications->lastPage(),
                'total' => $notifications->total(),
            ],
        ]);
    }

    /**
     * Mark a single notification as read.
     */
    public function markAsRead(Request $request, string $id): JsonResponse
    {
        $notification = UserNotification::where('user_id', $request->user()->id)->findOrFail($id);

        if (! $notification->is_read) {
            $notification->update([
                'is_read' => true,
                'read_at' => Carbon::now(),
            ]);
        }

        return response()->json([
            'message' => 'Уведомление отмечено как прочитанное',
            'data' => $notification,
        ]);
    }

    /**
     * Mark all user notifications as read.
     */
    public function markAllAsRead(Request $request): JsonResponse
    {
        $updated = UserNotification::where('user_id', $request->user()->id)
            ->where('is_read', false)
            ->update([
                'is_read' => true,
                'read_at' => Carbon::now(),
            ]);

        return response()->json([
            'message' => 'Все уведомления отмечены как прочитанные',
            'updated_count' => $updated,
        ]);
    }

    /**
     * Delete a notification.
     */
    public function destroy(Request $request, string $id): JsonResponse
    {
        $notification = UserNotification::where('user_id', $request->user()->id)->findOrFail($id);
        $notification->delete();

        return response()->json(['message' => 'Уведомление успешно удалено']);
    }

    /**
     * Get user notification preferences.
     */
    public function getPreferences(Request $request): JsonResponse
    {
        $prefs = $request->user()->getNotificationPreferences();

        return response()->json([
            'data' => [
                'budget_alerts' => $prefs->budget_alerts,
                'loan_reminders' => $prefs->loan_reminders,
                'debt_reminders' => $prefs->debt_reminders,
                'goal_milestones' => $prefs->goal_milestones,
                'monthly_reports' => $prefs->monthly_reports,
                'recurring_reminders' => $prefs->recurring_reminders,
                'remind_days_before' => $prefs->remind_days_before,
            ],
        ]);
    }

    /**
     * Update user notification preferences.
     */
    public function updatePreferences(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'budget_alerts' => 'nullable|boolean',
            'loan_reminders' => 'nullable|boolean',
            'debt_reminders' => 'nullable|boolean',
            'goal_milestones' => 'nullable|boolean',
            'monthly_reports' => 'nullable|boolean',
            'recurring_reminders' => 'nullable|boolean',
            'remind_days_before' => 'nullable|integer|min:1|max:30',
        ]);

        $prefs = $request->user()->getNotificationPreferences();
        $prefs->update(array_filter($validated, fn ($v) => ! is_null($v)));

        return response()->json([
            'message' => 'Настройки уведомлений успешно обновлены',
            'data' => [
                'budget_alerts' => $prefs->budget_alerts,
                'loan_reminders' => $prefs->loan_reminders,
                'debt_reminders' => $prefs->debt_reminders,
                'goal_milestones' => $prefs->goal_milestones,
                'monthly_reports' => $prefs->monthly_reports,
                'recurring_reminders' => $prefs->recurring_reminders,
                'remind_days_before' => $prefs->remind_days_before,
            ],
        ]);
    }

    /**
     * Send a test notification.
     */
    public function sendTest(Request $request): JsonResponse
    {
        $notification = $this->dispatcher->sendToUser(
            $request->user(),
            'test_notification',
            'Тестовое уведомление',
            'Система уведомлений работает корректно!',
            ['timestamp' => now()->toISOString()]
        );

        return response()->json([
            'message' => 'Тестовое уведомление отправлено',
            'data' => $notification,
        ]);
    }
}
