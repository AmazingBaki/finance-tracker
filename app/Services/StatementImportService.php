<?php

namespace App\Services;

use App\Models\Account;
use App\Models\Category;
use App\Models\StatementImport;
use App\Models\Transaction;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Shuchkin\SimpleXLS;
use Shuchkin\SimpleXLSX;

class StatementImportService
{
    public function __construct(
        protected TransactionService $transactionService
    ) {}

    /**
     * Preview and analyze a bank statement file.
     *
     * @param  string  $bankTemplate  ('universal', 'optima', 'mbank', 'demir')
     */
    public function preview(
        UploadedFile $file,
        User $user,
        Account $account,
        string $bankTemplate = 'universal',
        array $columnMapping = []
    ): array {
        $rawRows = $this->parseFileToRows($file);

        if (empty($rawRows)) {
            return [
                'bank' => $bankTemplate,
                'file_name' => $file->getClientOriginalName(),
                'headers' => [],
                'rows' => [],
                'summary' => [
                    'total_rows' => 0,
                    'duplicate_count' => 0,
                    'total_income' => 0.0,
                    'total_expense' => 0.0,
                ],
            ];
        }

        // Find header row and data rows
        [$headerIndex, $headers, $dataRows] = $this->detectHeaderAndDataRows($rawRows, $bankTemplate);

        // Preload user's categories for category guessing
        $categories = Category::where('user_id', $user->id)
            ->orWhereNull('user_id')
            ->get();

        $parsedRows = [];
        $totalIncome = 0.0;
        $totalExpense = 0.0;
        $duplicateCount = 0;
        $seenInBatch = [];

        foreach ($dataRows as $index => $row) {
            $parsed = $this->parseRow(
                $row,
                $headers,
                $bankTemplate,
                $columnMapping,
                $categories,
                $account
            );

            if (! $parsed) {
                continue;
            }

            // In-batch duplicate check
            $batchKey = $parsed['date'].'|'.number_format($parsed['amount'], 2, '.', '').'|'.$parsed['type'].'|'.mb_strtolower($parsed['description']);
            if (isset($seenInBatch[$batchKey])) {
                $parsed['is_duplicate'] = true;
                $parsed['duplicate_reason'] = 'Дубликат внутри файла выписки';
                $parsed['selected'] = false;
            } else {
                $seenInBatch[$batchKey] = true;
            }

            if ($parsed['is_duplicate']) {
                $duplicateCount++;
            }

            if ($parsed['type'] === 'income') {
                $totalIncome += $parsed['amount'];
            } else {
                $totalExpense += $parsed['amount'];
            }

            $parsed['temp_id'] = 'row_'.$index;
            $parsedRows[] = $parsed;
        }

        return [
            'bank' => $bankTemplate,
            'file_name' => $file->getClientOriginalName(),
            'headers' => $headers,
            'rows' => $parsedRows,
            'summary' => [
                'total_rows' => count($parsedRows),
                'duplicate_count' => $duplicateCount,
                'total_income' => round($totalIncome, 2),
                'total_expense' => round($totalExpense, 2),
            ],
        ];
    }

    /**
     * Confirm and execute the import of selected rows.
     */
    public function confirm(
        User $user,
        Account $account,
        string $bankTemplate,
        string $fileName,
        array $rows
    ): array {
        return DB::transaction(function () use ($user, $account, $bankTemplate, $fileName, $rows) {
            $importedCount = 0;
            $skippedCount = 0;
            $errorCount = 0;
            $totalIncome = 0.0;
            $totalExpense = 0.0;

            foreach ($rows as $row) {
                // If row is deselected or amount <= 0, skip
                if (empty($row['selected']) || floatval($row['amount']) <= 0) {
                    $skippedCount++;

                    continue;
                }

                try {
                    $amount = floatval($row['amount']);
                    $type = in_array($row['type'], ['income', 'expense']) ? $row['type'] : 'expense';
                    $categoryId = ! empty($row['category_id']) ? $row['category_id'] : null;
                    $description = ! empty($row['description']) ? trim($row['description']) : 'Банковская выписка';
                    $date = ! empty($row['date']) ? Carbon::parse($row['date'])->toDateString() : Carbon::today()->toDateString();

                    $this->transactionService->create($user, [
                        'account_id' => $account->id,
                        'category_id' => $categoryId,
                        'type' => $type,
                        'amount' => $amount,
                        'transaction_date' => $date,
                        'description' => $description,
                    ]);

                    $importedCount++;
                    if ($type === 'income') {
                        $totalIncome += $amount;
                    } else {
                        $totalExpense += $amount;
                    }
                } catch (\Throwable $e) {
                    $errorCount++;
                }
            }

            $import = StatementImport::create([
                'user_id' => $user->id,
                'account_id' => $account->id,
                'bank_name' => $bankTemplate,
                'file_name' => $fileName,
                'total_rows' => count($rows),
                'imported_count' => $importedCount,
                'skipped_count' => $skippedCount,
                'error_count' => $errorCount,
                'total_income' => $totalIncome,
                'total_expense' => $totalExpense,
                'status' => 'completed',
            ]);

            return [
                'import_id' => $import->id,
                'imported_count' => $importedCount,
                'skipped_count' => $skippedCount,
                'error_count' => $errorCount,
                'total_income' => round($totalIncome, 2),
                'total_expense' => round($totalExpense, 2),
                'account' => $account->fresh(),
            ];
        });
    }

    /**
     * Read uploaded file content into 2D array of rows.
     */
    protected function parseFileToRows(UploadedFile $file): array
    {
        $extension = strtolower($file->getClientOriginalExtension());
        $path = $file->getRealPath();

        if ($extension === 'xlsx') {
            if ($xlsx = SimpleXLSX::parse($path)) {
                return $xlsx->rows();
            }
        }

        if ($extension === 'xls') {
            if ($xls = SimpleXLS::parse($path)) {
                return $xls->rows();
            }

            return [];
        }

        // CSV / TSV fallback
        $content = file_get_contents($path);
        if ($content === false) {
            return [];
        }

        // Remove UTF-8 BOM if present
        $bom = pack('H*', 'EFBBBF');
        $content = preg_replace("/^$bom/", '', $content);

        // Detect delimiter: comma, semicolon, tab
        $delimiters = [';', ',', "\t"];
        $bestDelimiter = ';';
        $maxCount = 0;
        $firstLines = array_slice(explode("\n", $content), 0, 5);
        $sample = implode("\n", $firstLines);

        foreach ($delimiters as $delim) {
            $count = substr_count($sample, $delim);
            if ($count > $maxCount) {
                $maxCount = $count;
                $bestDelimiter = $delim;
            }
        }

        $lines = explode("\n", $content);
        $rows = [];
        foreach ($lines as $line) {
            $trimmed = trim($line);
            if ($trimmed === '') {
                continue;
            }
            $row = str_getcsv($trimmed, $bestDelimiter);
            $rows[] = array_map('trim', $row);
        }

        return $rows;
    }

    /**
     * Detect header row and separate data rows.
     */
    protected function detectHeaderAndDataRows(array $rawRows, string $bankTemplate): array
    {
        $headerKeywords = ['дата', 'date', 'сумма', 'amount', 'расход', 'приход', 'дебет', 'кредит', 'описание', 'контрагент', 'description'];

        $headerIndex = 0;
        foreach ($rawRows as $idx => $row) {
            $matchCount = 0;
            foreach ($row as $cell) {
                $lower = mb_strtolower(trim((string) $cell));
                foreach ($headerKeywords as $kw) {
                    if (str_contains($lower, $kw)) {
                        $matchCount++;
                        break;
                    }
                }
            }
            if ($matchCount >= 2) {
                $headerIndex = $idx;
                break;
            }
        }

        $headers = array_map('trim', $rawRows[$headerIndex] ?? []);
        $dataRows = array_slice($rawRows, $headerIndex + 1);

        return [$headerIndex, $headers, $dataRows];
    }

    /**
     * Parse an individual statement row into structured transaction attributes.
     */
    protected function parseRow(
        array $row,
        array $headers,
        string $bankTemplate,
        array $columnMapping,
        $categories,
        Account $account
    ): ?array {
        // Filter out empty rows
        $nonEmpty = array_filter($row, fn ($c) => trim((string) $c) !== '');
        if (count($nonEmpty) < 2) {
            return null;
        }

        $date = null;
        $amount = 0.0;
        $type = 'expense';
        $description = '';
        $merchant = '';

        // Template specific resolution
        switch ($bankTemplate) {
            case 'optima':
                // Optima typical: [0] Date, [1] Description/Receiver, [2] Debit, [3] Credit, [4] Balance
                $date = $this->findCellByKeywords($row, $headers, ['дата', 'date']) ?? ($row[0] ?? null);
                $description = $this->findCellByKeywords($row, $headers, ['описание', 'контрагент', 'детали']) ?? ($row[1] ?? '');
                $debit = $this->parseAmount($this->findCellByKeywords($row, $headers, ['расход', 'дебет', 'списание']));
                $credit = $this->parseAmount($this->findCellByKeywords($row, $headers, ['приход', 'кредит', 'зачисление']));

                if ($credit > 0) {
                    $type = 'income';
                    $amount = $credit;
                } else {
                    $type = 'expense';
                    $amount = $debit > 0 ? $debit : $this->parseAmount($row[2] ?? 0);
                }
                break;

            case 'mbank':
                // MBank typical: [0] Date, [1] Type/Title, [2] Amount (can be negative or positive), [3] Category/Description
                $date = $this->findCellByKeywords($row, $headers, ['дата', 'date']) ?? ($row[0] ?? null);
                $rawAmount = $this->findCellByKeywords($row, $headers, ['сумма', 'amount']) ?? ($row[2] ?? '0');
                $description = $this->findCellByKeywords($row, $headers, ['описание', 'контрагент', 'детали', 'назначение']) ?? ($row[1] ?? '');

                $parsedAmount = $this->parseAmount($rawAmount);
                $rawType = mb_strtolower((string) $this->findCellByKeywords($row, $headers, ['тип', 'type']));

                if (str_contains($rawAmount, '-') || str_contains($rawType, 'расход') || str_contains($rawType, 'списание') || str_contains($rawType, 'оплата')) {
                    $type = 'expense';
                    $amount = abs($parsedAmount);
                } elseif (str_contains($rawType, 'доход') || str_contains($rawType, 'пополнение') || str_contains($rawType, 'перевод от') || str_contains($rawType, 'приход')) {
                    $type = 'income';
                    $amount = abs($parsedAmount);
                } else {
                    $type = $parsedAmount >= 0 ? 'income' : 'expense';
                    $amount = abs($parsedAmount);
                }
                break;

            case 'demir':
                // Demir typical: [0] Date, [1] Description, [2] Debit, [3] Credit
                $date = $this->findCellByKeywords($row, $headers, ['date', 'дата']) ?? ($row[0] ?? null);
                $description = $this->findCellByKeywords($row, $headers, ['description', 'описание']) ?? ($row[1] ?? '');
                $debit = $this->parseAmount($this->findCellByKeywords($row, $headers, ['debit', 'дебет', 'расход']));
                $credit = $this->parseAmount($this->findCellByKeywords($row, $headers, ['credit', 'кредит', 'приход']));

                if ($credit > 0) {
                    $type = 'income';
                    $amount = $credit;
                } else {
                    $type = 'expense';
                    $amount = $debit;
                }
                break;

            case 'universal':
            default:
                // Check custom column mapping if passed
                if (! empty($columnMapping['date']) && isset($row[$columnMapping['date']])) {
                    $date = $row[$columnMapping['date']];
                } else {
                    $date = $this->findCellByKeywords($row, $headers, ['дата', 'date', 'время']);
                }

                if (! empty($columnMapping['description']) && isset($row[$columnMapping['description']])) {
                    $description = $row[$columnMapping['description']];
                } else {
                    $description = $this->findCellByKeywords($row, $headers, ['описание', 'контрагент', 'детали', 'назначение', 'description', 'merchant']) ?? '';
                }

                // Check if separate income and expense columns are mapped or exist
                $incomeCol = $columnMapping['income'] ?? null;
                $expenseCol = $columnMapping['expense'] ?? null;
                $credit = $incomeCol !== null && isset($row[$incomeCol]) ? $this->parseAmount($row[$incomeCol]) : $this->parseAmount($this->findCellByKeywords($row, $headers, ['приход', 'кредит', 'credit', 'income']));
                $debit = $expenseCol !== null && isset($row[$expenseCol]) ? $this->parseAmount($row[$expenseCol]) : $this->parseAmount($this->findCellByKeywords($row, $headers, ['расход', 'дебет', 'debit', 'expense']));

                if ($credit > 0) {
                    $type = 'income';
                    $amount = $credit;
                } elseif ($debit > 0) {
                    $type = 'expense';
                    $amount = $debit;
                } else {
                    $amountCol = $columnMapping['amount'] ?? null;
                    $rawAmount = $amountCol !== null && isset($row[$amountCol]) ? $row[$amountCol] : $this->findCellByKeywords($row, $headers, ['сумма', 'amount', 'сумма операции']);
                    $parsed = $this->parseAmount($rawAmount);

                    if (str_contains((string) $rawAmount, '-') || $parsed < 0) {
                        $type = 'expense';
                        $amount = abs($parsed);
                    } else {
                        // Check type keywords
                        $typeStr = mb_strtolower((string) $this->findCellByKeywords($row, $headers, ['тип', 'type', 'вид операции']));
                        if (str_contains($typeStr, 'расход') || str_contains($typeStr, 'списание') || str_contains($typeStr, 'оплата') || str_contains($typeStr, 'покупка')) {
                            $type = 'expense';
                        } else {
                            $type = 'income';
                        }
                        $amount = abs($parsed);
                    }
                }
                break;
        }

        // Validate date
        $standardDate = $this->normalizeDate($date);
        if (! $standardDate || $amount <= 0) {
            return null;
        }

        $merchant = $this->extractMerchant($description);
        $suggestedCategory = $this->guessCategory($description, $type, $categories);

        // Check duplicate against existing transactions
        $duplicateCheck = $this->checkDatabaseDuplicate($account->id, $standardDate, $amount, $type, $description);

        return [
            'date' => $standardDate,
            'amount' => round($amount, 2),
            'type' => $type,
            'description' => trim($description) ?: 'Операция по выписке',
            'merchant' => $merchant,
            'suggested_category_id' => $suggestedCategory?->id,
            'suggested_category_name' => $suggestedCategory?->name,
            'category_id' => $suggestedCategory?->id,
            'is_duplicate' => $duplicateCheck['is_duplicate'],
            'duplicate_reason' => $duplicateCheck['reason'],
            'selected' => ! $duplicateCheck['is_duplicate'],
        ];
    }

    /**
     * Parse numeric amount string.
     */
    protected function parseAmount($value): float
    {
        if ($value === null) {
            return 0.0;
        }

        $clean = trim((string) $value);
        // Remove spaces, currency symbols
        $clean = preg_replace('/[^\d\.,\-+]/u', '', $clean);

        // Handle negative in parentheses: (120.50) -> -120.50
        if (str_starts_with($clean, '(') && str_ends_with($clean, ')')) {
            $clean = '-'.trim($clean, '()');
        }

        // Handle European/Russian comma: 1.250,50 -> 1250.50 or 1250,50 -> 1250.50
        if (str_contains($clean, ',') && str_contains($clean, '.')) {
            if (strrpos($clean, ',') > strrpos($clean, '.')) {
                // Comma is decimal separator (e.g. 1.250,50)
                $clean = str_replace('.', '', $clean);
                $clean = str_replace(',', '.', $clean);
            } else {
                // Dot is decimal separator (e.g. 1,250.50)
                $clean = str_replace(',', '', $clean);
            }
        } elseif (str_contains($clean, ',')) {
            $clean = str_replace(',', '.', $clean);
        }

        return floatval($clean);
    }

    /**
     * Normalize various date formats to YYYY-MM-DD.
     */
    protected function normalizeDate($value): ?string
    {
        if (empty($value)) {
            return null;
        }

        $trimmed = trim((string) $value);

        // If Excel numeric date serial
        if (is_numeric($trimmed) && $trimmed > 20000 && $trimmed < 70000) {
            // Excel epoch is 1899-12-30
            return Carbon::create(1899, 12, 30)->addDays((int) $trimmed)->toDateString();
        }

        // Try standard parsing
        $formats = [
            'Y-m-d',
            'd.m.Y',
            'd/m/Y',
            'd-m-Y',
            'Y.m.d',
            'Y/m/d',
            'd.m.Y H:i',
            'd.m.Y H:i:s',
            'Y-m-d H:i:s',
        ];

        foreach ($formats as $fmt) {
            try {
                $dt = Carbon::createFromFormat($fmt, $trimmed);
                if ($dt) {
                    return $dt->toDateString();
                }
            } catch (\Throwable) {
                continue;
            }
        }

        try {
            return Carbon::parse($trimmed)->toDateString();
        } catch (\Throwable) {
            return null;
        }
    }

    /**
     * Guess category from transaction description and keywords.
     */
    protected function guessCategory(string $description, string $type, $categories): ?Category
    {
        $desc = mb_strtolower($description);

        $rules = [
            'Продукты' => ['globus', 'глобус', 'народный', 'narodnyi', 'супермаркет', 'маркет', 'supermarket', 'фрунзе', 'frunze', 'spar', 'спар', 'ашан', 'магнит', 'продукты', 'магазин у дома', 'хлеб', 'мясо'],
            'Кафе и рестораны' => ['кафе', 'cafe', 'ресторан', 'restaurant', 'coffee', 'кофейня', 'do-do', 'dodo', 'додо', 'бургер', 'burger', 'пицца', 'pizza', 'фастфуд', 'kfc', 'bar', 'паб', 'столовая', 'нават', 'чайхана'],
            'Транспорт' => ['яндекс такси', 'yandex', 'uber', 'такси', 'taxi', 'бензин', 'азс', 'газпром', 'gazprom', 'бишкек петролеум', 'bishkek petroleum', 'red petroleum', 'тосмарт', 'парковка', 'мойка', 'авто'],
            'Здоровье' => ['аптека', 'pharmacy', 'неман', 'лекарь', 'клиника', 'clinic', 'стоматолог', 'анализ', 'бонецкий', 'медицин', 'госпиталь', 'больница'],
            'Коммунальные услуги' => ['северэлектро', 'бишкекводоканал', 'тазалык', 'газпром сбыт', 'жкх', 'коммунал', 'энергосбыт', 'теплосеть', 'бишкектепло'],
            'Связь и интернет' => ['megacom', 'mega', 'beeline', 'билайн', 'o!', 'ошка', 'акнет', 'aknet', 'сайма', 'telecom', 'телеком', 'интернет'],
            'Развлечения' => ['кино', 'cinema', 'steam', 'netflix', 'spotify', 'яндекс плюс', 'google play', 'app store', 'плеймаркет', 'боулинг', 'бильярд'],
            'Зарплата' => ['зарплата', 'salary', 'аванс', 'начисление зп', 'гонорар', 'премия', 'выплата зп'],
            'Переводы' => ['перевод', 'transfer', 'пополнение карты', 'mbank перевод', 'optima перевод'],
        ];

        // Search matching category keyword
        foreach ($rules as $categoryName => $keywords) {
            foreach ($keywords as $kw) {
                if (str_contains($desc, $kw)) {
                    // Find in user's categories
                    $cat = $categories->first(function ($c) use ($categoryName, $type) {
                        return mb_strtolower($c->name) === mb_strtolower($categoryName) && $c->type === $type;
                    });
                    if ($cat) {
                        return $cat;
                    }
                    // Or match by partial name
                    $catPartial = $categories->first(function ($c) use ($categoryName) {
                        return str_contains(mb_strtolower($c->name), mb_strtolower($categoryName));
                    });
                    if ($catPartial) {
                        return $catPartial;
                    }
                }
            }
        }

        return null;
    }

    /**
     * Extract merchant name from description.
     */
    protected function extractMerchant(string $description): string
    {
        $knownMerchants = [
            'Globus' => ['globus', 'глобус'],
            'Народный' => ['народный', 'narodnyi'],
            'Фрунзе' => ['фрунзе', 'frunze'],
            'Яндекс Go' => ['yandex', 'яндекс'],
            'Газпромнефть' => ['газпром', 'gazprom'],
            'Red Petroleum' => ['red petroleum', 'ред петролеум'],
            'Bishkek Petroleum' => ['бишкек петролеум'],
            'Dodo Pizza' => ['dodo', 'додо'],
            'KFC' => ['kfc'],
            'Неман Фарм' => ['неман'],
            'Лекарь' => ['лекарь'],
            'Акнет' => ['акнет', 'aknet'],
            'O!' => ['о!'],
            'Beeline' => ['beeline', 'билайн'],
            'Mega' => ['megacom', 'mega'],
        ];

        $desc = mb_strtolower($description);
        foreach ($knownMerchants as $name => $aliases) {
            foreach ($aliases as $alias) {
                if (str_contains($desc, $alias)) {
                    return $name;
                }
            }
        }

        // Fallback: take first 2-3 words
        $words = explode(' ', trim($description));

        return implode(' ', array_slice($words, 0, 3));
    }

    /**
     * Check if a transaction already exists in the database.
     */
    protected function checkDatabaseDuplicate(
        string $accountId,
        string $date,
        float $amount,
        string $type,
        string $description
    ): array {
        $dt = Carbon::parse($date);

        // Search for existing transaction with same account, same amount, same type, within +/- 1 day
        $existing = Transaction::where('account_id', $accountId)
            ->where('type', $type)
            ->where('amount', $amount)
            ->whereBetween('transaction_date', [
                $dt->copy()->subDay()->toDateString(),
                $dt->copy()->addDay()->toDateString(),
            ])
            ->first();

        if ($existing) {
            return [
                'is_duplicate' => true,
                'reason' => "Обнаружена существующая операция от {$existing->transaction_date->format('d.m.Y')} на сумму {$existing->amount} (".($existing->description ?: 'без описания').')',
            ];
        }

        return [
            'is_duplicate' => false,
            'reason' => null,
        ];
    }

    /**
     * Helper to find cell value by matching header keywords.
     */
    protected function findCellByKeywords(array $row, array $headers, array $keywords)
    {
        foreach ($headers as $colIndex => $header) {
            $hLower = mb_strtolower(trim((string) $header));
            foreach ($keywords as $kw) {
                if (str_contains($hLower, $kw)) {
                    return $row[$colIndex] ?? null;
                }
            }
        }

        return null;
    }
}
