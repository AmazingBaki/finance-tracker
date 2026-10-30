<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\BankLogo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class BankLogoController extends Controller
{
    public function index(): JsonResponse
    {
        $logos = BankLogo::query()
            ->where('is_active', true)
            ->orderBy('name')
            ->get()
            ->map(fn (BankLogo $logo) => [
                'id' => $logo->id,
                'name' => $logo->name,
                'code' => $logo->code,
                'color' => $logo->color,
                'logo_url' => $logo->logo_url,
            ]);

        return response()->json(['data' => $logos]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'code' => ['nullable', 'string', 'max:64', 'unique:bank_logos,code'],
            'color' => ['nullable', 'string', 'max:16'],
            'logo' => ['nullable', 'file', 'mimes:svg,png,jpg,jpeg,webp', 'max:2048'],
            'logo_url' => ['nullable', 'url', 'max:500'],
        ]);

        $logoPath = $data['logo_url'] ?? null;

        if ($request->hasFile('logo')) {
            $file = $request->file('logo');
            $filename = Str::slug($data['name']).'-'.time().'.'.$file->getClientOriginalExtension();
            $logoPath = $file->storeAs('bank_logos', $filename, 'public');
        }

        $bankLogo = BankLogo::create([
            'name' => $data['name'],
            'code' => $data['code'] ?? Str::slug($data['name']),
            'color' => $data['color'] ?? '#3B82F6',
            'logo_path' => $logoPath,
            'is_active' => true,
        ]);

        return response()->json([
            'message' => 'Логотип банка успешно добавлен',
            'data' => [
                'id' => $bankLogo->id,
                'name' => $bankLogo->name,
                'code' => $bankLogo->code,
                'color' => $bankLogo->color,
                'logo_url' => $bankLogo->logo_url,
            ],
        ], 201);
    }

    public function destroy(string $id): JsonResponse
    {
        $logo = BankLogo::findOrFail($id);
        if ($logo->logo_path && ! str_starts_with($logo->logo_path, 'http')) {
            Storage::disk('public')->delete($logo->logo_path);
        }
        $logo->delete();

        return response()->json(['message' => 'Логотип удален']);
    }
}

