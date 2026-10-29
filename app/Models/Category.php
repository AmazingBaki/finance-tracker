<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Category extends Model
{
    use HasUuids;

    protected $fillable = [
        'user_id', 'parent_id', 'type', 'name', 'icon', 'color', 'bank_logo_id', 'is_system', 'is_archived',
    ];

    protected function casts(): array
    {
        return ['is_system' => 'boolean', 'is_archived' => 'boolean'];
    }

    public function bankLogo(): BelongsTo
    {
        return $this->belongsTo(BankLogo::class, 'bank_logo_id');
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(self::class, 'parent_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(self::class, 'parent_id');
    }
}
