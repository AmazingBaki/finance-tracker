<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CategoryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'parent_id' => $this->parent_id,
            'type' => $this->type,
            'name' => $this->name,
            'icon' => $this->icon,
            'color' => $this->color,
            'is_system' => $this->is_system,
            'is_archived' => $this->is_archived,
        ];
    }
}
