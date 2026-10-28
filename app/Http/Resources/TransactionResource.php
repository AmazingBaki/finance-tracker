<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'amount' => $this->amount,
            'amount_in_base_currency' => $this->amount_in_base_currency,
            'exchange_rate' => $this->exchange_rate,
            'transaction_date' => $this->transaction_date,
            'merchant' => $this->merchant,
            'description' => $this->description,
            'transfer_id' => $this->transfer_id,
            'transfer' => new TransferResource($this->whenLoaded('transfer')),
            'account' => new AccountResource($this->whenLoaded('account')),
            'category' => new CategoryResource($this->whenLoaded('category')),
            'attachments' => TransactionAttachmentResource::collection(
                $this->whenLoaded('attachments'),
            ),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
