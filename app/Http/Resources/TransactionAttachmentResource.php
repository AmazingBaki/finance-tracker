<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransactionAttachmentResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        if (is_null($this->resource)) {
            return [];
        }

        return [
            'id' => $this->resource->id,
            'original_name' => $this->resource->original_name,
            'mime_type' => $this->resource->mime_type,
            'size' => $this->resource->size,
            'download_url' => route(
                'transaction-attachments.download',
                $this->resource,
                false,
            ),
            'created_at' => $this->resource->created_at,
        ];
    }
}
