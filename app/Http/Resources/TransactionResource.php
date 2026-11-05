<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        if (is_null($this->resource)) {
            return [];
        }

        return [
            'id' => $this->id,
            'account_id' => $this->account_id,
            'category_id' => $this->category_id,
            'type' => $this->type,
            'amount' => $this->amount,
            'amount_in_base_currency' => $this->amount_in_base_currency,
            'exchange_rate' => $this->exchange_rate,
            'transaction_date' => $this->transaction_date,
            'merchant' => $this->merchant,
            'description' => $this->description,
            'transfer_id' => $this->transfer_id,
            'transfer' => $this->transfer ? new TransferResource($this->transfer) : null,
            'account' => $this->account ? new AccountResource($this->account) : null,
            'category' => $this->category ? new CategoryResource($this->category) : null,
            'attachments' => TransactionAttachmentResource::collection(
                $this->whenLoaded('attachments') ?? [],
            ),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
