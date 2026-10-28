<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreTransactionAttachmentRequest;
use App\Http\Resources\TransactionAttachmentResource;
use App\Models\Transaction;
use App\Models\TransactionAttachment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class TransactionAttachmentController extends Controller
{
    public function store(
        StoreTransactionAttachmentRequest $request,
        string $transaction,
    ): JsonResponse {
        $transactionModel = Transaction::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($transaction);
        $file = $request->file('file');
        $disk = config('filesystems.default');
        $path = $file->store(
            "users/{$request->user()->id}/transactions/{$transactionModel->id}",
            $disk,
        );

        abort_if($path === false, 500, 'Не удалось сохранить файл.');

        $attachment = $transactionModel->attachments()->create([
            'user_id' => $request->user()->id,
            'disk' => $disk,
            'path' => $path,
            'original_name' => $file->getClientOriginalName(),
            'mime_type' => $file->getMimeType() ?? 'application/octet-stream',
            'size' => $file->getSize(),
        ]);

        return (new TransactionAttachmentResource($attachment))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function download(Request $request, string $attachment): StreamedResponse
    {
        $model = $this->findOwned($request, $attachment);

        return Storage::disk($model->disk)->download(
            $model->path,
            $model->original_name,
            ['Content-Type' => $model->mime_type],
        );
    }

    public function destroy(Request $request, string $attachment): Response
    {
        $model = $this->findOwned($request, $attachment);
        Storage::disk($model->disk)->delete($model->path);
        $model->delete();

        return response()->noContent();
    }

    private function findOwned(Request $request, string $id): TransactionAttachment
    {
        return TransactionAttachment::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);
    }
}
