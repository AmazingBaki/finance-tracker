<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ConfirmImportRequest;
use App\Http\Requests\PreviewImportRequest;
use App\Http\Resources\AccountResource;
use App\Http\Resources\StatementImportResource;
use App\Models\Account;
use App\Models\StatementImport;
use App\Services\StatementImportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ImportController extends Controller
{
    public function __construct(
        protected StatementImportService $importService
    ) {}

    /**
     * Preview and analyze a bank statement file before importing.
     */
    public function preview(PreviewImportRequest $request): JsonResponse
    {
        $user = $request->user();
        $account = Account::where('id', $request->account_id)
            ->where('user_id', $user->id)
            ->firstOrFail();

        $columnMapping = [
            'date' => $request->column_date,
            'amount' => $request->column_amount,
            'description' => $request->column_description,
            'type' => $request->column_type,
            'income' => $request->column_income,
            'expense' => $request->column_expense,
        ];

        $previewData = $this->importService->preview(
            $request->file('file'),
            $user,
            $account,
            $request->input('bank', 'universal'),
            $columnMapping
        );

        return response()->json([
            'status' => 'success',
            'data' => $previewData,
        ]);
    }

    /**
     * Confirm and execute the import of selected transactions.
     */
    public function confirm(ConfirmImportRequest $request): JsonResponse
    {
        $user = $request->user();
        $account = Account::where('id', $request->account_id)
            ->where('user_id', $user->id)
            ->firstOrFail();

        $result = $this->importService->confirm(
            $user,
            $account,
            $request->input('bank', 'universal'),
            $request->input('file_name'),
            $request->input('rows')
        );

        return response()->json([
            'status' => 'success',
            'message' => 'Выписка успешно импортирована',
            'data' => [
                'import_id' => $result['import_id'],
                'imported_count' => $result['imported_count'],
                'skipped_count' => $result['skipped_count'],
                'error_count' => $result['error_count'],
                'total_income' => $result['total_income'],
                'total_expense' => $result['total_expense'],
                'account' => new AccountResource($result['account']),
            ],
        ]);
    }

    /**
     * List user's past statement imports.
     */
    public function index(Request $request): JsonResponse
    {
        $imports = StatementImport::with('account')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->paginate($request->input('per_page', 15));

        return response()->json([
            'status' => 'success',
            'data' => StatementImportResource::collection($imports->items()),
            'meta' => [
                'current_page' => $imports->currentPage(),
                'last_page' => $imports->lastPage(),
                'per_page' => $imports->perPage(),
                'total' => $imports->total(),
            ],
        ]);
    }

    /**
     * View details of a specific import.
     */
    public function show(Request $request, string $id): JsonResponse
    {
        $import = StatementImport::with('account')
            ->where('id', $id)
            ->where('user_id', $request->user()->id)
            ->firstOrFail();

        return response()->json([
            'status' => 'success',
            'data' => new StatementImportResource($import),
        ]);
    }
}
