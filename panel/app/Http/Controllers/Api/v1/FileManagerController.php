<?php

namespace App\Http\Controllers\Api\v1;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Crypt;

/**
 * Class FileManagerController
 * Handles proxying file manager requests from the React Dashboard to the target Go Agent over gRPC.
 */
class FileManagerController extends Controller
{
    /**
     * Get a client wrapper for the Go Server Agent gRPC connection.
     * This is a mock constructor for architecture illustration.
     */
    protected function getAgentClient(string $serverId)
    {
        // 1. Fetch server from DB
        // $server = Server::findOrFail($serverId);
        // 2. Fetch decrypt agent credentials
        // $token = Crypt::decryptString($server->agent_token);
        // 3. Establish gRPC Client connection with signed metadata headers:
        // return new ServerAgentServiceClient($server->ip_address . ':' . $server->agent_port, [
        //     'credentials' => Grpc\ChannelCredentials::createSsl(file_get_contents(storage_path('certs/ca.crt'))),
        // ]);
        return new class {
            public function ListDirectory($req) {
                return (object)[
                    'success' => true,
                    'message' => 'Directory contents loaded.',
                    'entries' => [
                        (object)['name' => 'index.php', 'is_dir' => false, 'size' => 450, 'mode' => 0644, 'mod_time' => time()],
                        (object)['name' => 'public', 'is_dir' => true, 'size' => 4096, 'mode' => 0755, 'mod_time' => time()],
                    ]
                ];
            }
            public function ReadFile($req) {
                return (object)[
                    'success' => true,
                    'message' => 'File loaded.',
                    'content' => '<?php echo "Welcome to MedPanel!";'
                ];
            }
            public function WriteFile($req) {
                return (object)['success' => true, 'message' => 'File written successfully.'];
            }
            public function DeletePath($req) {
                return (object)['success' => true, 'message' => 'Path deleted successfully.'];
            }
            public function ChangePermissions($req) {
                return (object)['success' => true, 'message' => 'Permissions updated successfully.'];
            }
            public function ArchivePaths($req) {
                return (object)['success' => true, 'message' => 'Archive operation completed.'];
            }
        };
    }

    /**
     * GET /api/v1/servers/{serverId}/files
     * List files and subfolders in a specific path.
     */
    public function index(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'path' => 'required|string',
        ]);

        try {
            $path = $request->input('path');
            $client = $this->getAgentClient($serverId);
            
            // Invoke gRPC ListDirectory
            $response = $client->ListDirectory((object)[
                'path' => $path
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'path' => $path,
                'entries' => $response->entries
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Index Error: " . $e->getMessage());
            return response()->json(['message' => 'Failed to retrieve directory listing.'], 500);
        }
    }

    /**
     * GET /api/v1/servers/{serverId}/files/read
     * Fetch text file contents for editing in dashboard code editor.
     */
    public function show(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'path' => 'required|string',
        ]);

        try {
            $path = $request->input('path');
            $client = $this->getAgentClient($serverId);

            // Invoke gRPC ReadFile
            $response = $client->ReadFile((object)[
                'path' => $path
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'path' => $path,
                'content' => $response->content
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Read Error: " . $e->getMessage());
            return response()->json(['message' => 'Failed to read file content.'], 500);
        }
    }

    /**
     * POST /api/v1/servers/{serverId}/files/write
     * Create or edit a file (write content to disk).
     */
    public function store(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'path' => 'required|string',
            'content' => 'present|string',
        ]);

        try {
            $path = $request->input('path');
            $content = $request->input('content');
            $client = $this->getAgentClient($serverId);

            // Invoke gRPC WriteFile
            $response = $client->WriteFile((object)[
                'path' => $path,
                'content' => $content
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'message' => 'File saved successfully.'
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Write Error: " . $e->getMessage());
            return response()->json(['message' => 'Failed to save file.'], 500);
        }
    }

    /**
     * POST /api/v1/servers/{serverId}/files/permissions
     * Chmod or Chown files.
     */
    public function permissions(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'path' => 'required|string',
            'mode' => 'nullable|integer',
            'owner' => 'nullable|string',
            'group' => 'nullable|string',
        ]);

        try {
            $client = $this->getAgentClient($serverId);

            $response = $client->ChangePermissions((object)[
                'path' => $request->input('path'),
                'mode' => $request->input('mode', 0),
                'owner' => $request->input('owner', ''),
                'group' => $request->input('group', ''),
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'message' => 'Permissions updated successfully.'
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Permissions Error: " . $e->getMessage());
            return response()->json(['message' => 'Failed to change permissions.'], 500);
        }
    }

    /**
     * POST /api/v1/servers/{serverId}/files/archive
     * Compress or decompress folders.
     */
    public function archive(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'action' => 'required|in:compress,extract',
            'target_zip' => 'required|string',
            'source_dir' => 'required|string',
            'files' => 'nullable|array',
        ]);

        try {
            $client = $this->getAgentClient($serverId);

            $response = $client->ArchivePaths((object)[
                'action' => $request->input('action'),
                'target_zip' => $request->input('target_zip'),
                'source_dir' => $request->input('source_dir'),
                'files' => $request->input('files', []),
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'message' => 'Archive operation completed successfully.'
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Archive Error: " . $e->getMessage());
            return response()->json(['message' => 'Archive operation failed.'], 500);
        }
    }

    /**
     * DELETE /api/v1/servers/{serverId}/files/delete
     * Delete files or folders recursively.
     */
    public function destroy(Request $request, string $serverId): JsonResponse
    {
        $request->validate([
            'path' => 'required|string',
        ]);

        try {
            $path = $request->input('path');
            $client = $this->getAgentClient($serverId);

            $response = $client->DeletePath((object)[
                'path' => $path
            ]);

            if (!$response->success) {
                return response()->json(['message' => $response->message], 400);
            }

            return response()->json([
                'success' => true,
                'message' => 'Path deleted successfully.'
            ]);
        } catch (\Exception $e) {
            Log::error("File Manager Delete Error: " . $e->getMessage());
            return response()->json(['message' => 'Failed to delete path.'], 500);
        }
    }
}
