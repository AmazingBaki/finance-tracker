<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransferResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        if (is_null($this->resource)) {
            return [];
        }

        return [
            'id' => $this->id,
            'from_account_id' => $this->from_account_id,
            'to_account_id' => $this->to_account_id,
            'source_amount' => $this->source_amount,
            'destination_amount' => $this->destination_amount,
            'exchange_rate' => $this->exchange_rate,
            'transaction_date' => $this->transaction_date,
            'description' => $this->description,
            'from_account' => $this->fromAccount ? new AccountResource($this->fromAccount) : null,
            'to_account' => $this->toAccount ? new AccountResource($this->toAccount) : null,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
