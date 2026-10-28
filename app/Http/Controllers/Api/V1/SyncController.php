<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\SyncService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SyncController extends Controller
{
    public function __construct(
        protected SyncService $syncService
    ) {}

    /**
     * Pull incremental changes from the server.
     */
    public function pull(Request $request): JsonResponse
    {
        $since = $request->query('since');
        $data = $this->syncService->pull($request->user(), $since);

        return response()->json([
            'status' => 'success',
            'data' => $data,
        ]);
    }

    /**
     * Push offline mutations from client sync queue to server.
     */
    public function push(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'mutations' => ['required', 'array'],
            'mutations.*.client_mutation_id' => ['required', 'string'],
            'mutations.*.entity_type' => ['required', 'string', 'in:transaction,account'],
            'mutations.*.entity_id' => ['nullable', 'string'],
            'mutations.*.action' => ['required', 'string', 'in:create,update,delete'],
            'mutations.*.payload' => ['nullable', 'array'],
        ]);

        $data = $this->syncService->push($request->user(), $validated['mutations']);

        return response()->json([
            'status' => 'success',
            'data' => $data,
        ]);
    }
}
