<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreCategoryRequest;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\ValidationException;

class CategoryController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $categories = Category::query()
            ->where(fn ($query) => $query->whereNull('user_id')->orWhere('user_id', $request->user()->id))
            ->when($request->string('type')->isNotEmpty(), fn ($query) => $query->where('type', $request->string('type')))
            ->orderBy('type')->orderBy('name')->get();

        return CategoryResource::collection($categories);
    }

    public function store(StoreCategoryRequest $request): CategoryResource
    {
        $data = $request->validated();
        $this->validateParent($request, $data);

        return new CategoryResource(Category::create([...$data, 'user_id' => $request->user()->id]));
    }

    public function update(StoreCategoryRequest $request, string $category): CategoryResource
    {
        $model = Category::query()->where('user_id', $request->user()->id)->findOrFail($category);
        $data = $request->validated();
        $this->validateParent($request, $data, $model);
        $model->update($data);

        return new CategoryResource($model->fresh());
    }

    public function destroy(Request $request, string $category): Response
    {
        Category::query()->where('user_id', $request->user()->id)->findOrFail($category)->update(['is_archived' => true]);

        return response()->noContent();
    }

    private function validateParent(Request $request, array $data, ?Category $category = null): void
    {
        if (empty($data['parent_id'])) {
            return;
        }

        $type = $data['type'] ?? $category?->type;
        $exists = Category::query()
            ->whereKey($data['parent_id'])
            ->where('type', $type)
            ->where(fn ($query) => $query->whereNull('user_id')->orWhere('user_id', $request->user()->id))
            ->exists();

        if (! $exists || $data['parent_id'] === $category?->id) {
            throw ValidationException::withMessages(['parent_id' => 'Invalid parent category.']);
        }
    }
}
