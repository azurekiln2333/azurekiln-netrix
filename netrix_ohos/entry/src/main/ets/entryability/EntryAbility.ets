
import {
  FlutterAbility,
  FlutterEngine,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
} from '@ohos/flutter_ohos';
import fs from '@ohos.file.fs';
import { util } from '@kit.ArkTS';
import { GeneratedPluginRegistrant } from '../plugins/GeneratedPluginRegistrant';

const STATE_CHANNEL = 'netrix/state';
const STATE_FILE = 'tool_state.json';
const MAX_STATE_BYTES = 256 * 1024;

class ToolStateHandler implements MethodCallHandler {
  private readonly statePath: string;

  constructor(filesDirectory: string) {
    this.statePath = `${filesDirectory}/${STATE_FILE}`;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    try {
      switch (call.method) {
        case 'readState':
          result.success(this.readState());
          return;
        case 'writeState':
          if (typeof call.args !== 'string') {
            result.error('invalid_arguments', 'State must be a JSON string.', null);
            return;
          }
          this.writeState(call.args);
          result.success(null);
          return;
        default:
          result.notImplemented();
      }
    } catch {
      result.error('storage_error', 'Unable to access the state file.', null);
    }
  }

  private readState(): string | null {
    if (!fs.accessSync(this.statePath)) return null;

    const stat = fs.statSync(this.statePath);
    if (stat.size > MAX_STATE_BYTES) {
      throw new Error('State file is too large.');
    }

    const file = fs.openSync(this.statePath, fs.OpenMode.READ_ONLY);
    try {
      const buffer = new ArrayBuffer(stat.size);
      const bytesRead = fs.readSync(file.fd, buffer);
      return new util.TextDecoder('utf-8').decode(
        new Uint8Array(buffer, 0, bytesRead),
      );
    } finally {
      fs.closeSync(file);
    }
  }

  private writeState(contents: string): void {
    if (contents.length > MAX_STATE_BYTES) {
      throw new Error('State file is too large.');
    }

    const file = fs.openSync(
      this.statePath,
      fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC,
    );
    try {
      fs.writeSync(file.fd, contents);
    } finally {
      fs.closeSync(file);
    }
  }
}

export default class EntryAbility extends FlutterAbility {
  configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    GeneratedPluginRegistrant.registerWith(flutterEngine)

    const stateChannel = new MethodChannel(
      flutterEngine.getDartExecutor(),
      STATE_CHANNEL,
    );
    stateChannel.setMethodCallHandler(new ToolStateHandler(this.context.filesDir));
  }
}
