<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreTransferRequest;
use App\Http\Resources\TransferResource;
use App\Models\Transfer;
use App\Services\TransferService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class TransferController extends Controller
{
    public function __construct(private readonly TransferService $service) {}

    public function store(StoreTransferRequest $request): TransferResource
    {
        return new TransferResource($this->service->create($request->user(), $request->validated()));
    }

    public function show(Request $request, string $transfer): TransferResource
    {
        return new TransferResource(
            $this->findOwned($request, $transfer)->load(['fromAccount.currency', 'toAccount.currency', 'transactions'])
        );
    }

    public function update(StoreTransferRequest $request, string $transfer): TransferResource
    {
        $model = $this->findOwned($request, $transfer);

        return new TransferResource($this->service->update($request->user(), $model, $request->validated()));
    }

    public function destroy(Request $request, string $transfer): Response
    {
        $model = $this->findOwned($request, $transfer);
        $this->service->delete($request->user(), $model);

        return response()->noContent();
    }

    private function findOwned(Request $request, string $id): Transfer
    {
        return Transfer::query()->where('user_id', $request->user()->id)->findOrFail($id);
    }
}
