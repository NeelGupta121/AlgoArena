import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios, { AxiosInstance } from 'axios';
import { Language, SubmissionStatus } from '@prisma/client';

// Judge0 CE language IDs (from GET /languages). Adjust to your Judge0 build.
const LANGUAGE_IDS: Record<Language, number> = {
  PYTHON: 71, // Python 3
  JAVA: 62, // OpenJDK
  CPP: 54, // C++ (GCC)
  JAVASCRIPT: 63, // Node.js
  GO: 60, // Go
};

export interface TestCaseInput {
  input: string;
  expectedOutput: string;
  ordinal?: number;
}

export interface CaseResult {
  ordinal: number;
  status: SubmissionStatus;
  runtimeMs: number | null;
  memoryKb: number | null;
  message?: string;
  // Populated only when includeIo=true (sample "Run"); NEVER for hidden cases.
  input?: string;
  expectedOutput?: string;
  actualOutput?: string;
}

export interface RunResult {
  status: SubmissionStatus; // aggregate verdict
  passedCount: number;
  totalCount: number;
  runtimeMs: number | null;
  memoryKb: number | null;
  message?: string;
  cases: CaseResult[];
}

@Injectable()
export class Judge0Service {
  private readonly logger = new Logger(Judge0Service.name);
  private readonly http: AxiosInstance;

  constructor(private readonly config: ConfigService) {
    const headers: Record<string, string> = {};

    // Hosted Judge0 on RapidAPI (free "Basic" plan): set JUDGE0_RAPIDAPI_KEY to
    // enable. When absent, fall back to a self-hosted Judge0 (X-Auth-Token).
    // Both expose the same REST API, so only the base URL + auth headers differ.
    const rapidApiKey = this.config.get<string>('JUDGE0_RAPIDAPI_KEY');
    const rapidApiHost =
      this.config.get<string>('JUDGE0_RAPIDAPI_HOST') ?? 'judge0-ce.p.rapidapi.com';

    let baseURL: string;
    if (rapidApiKey) {
      baseURL = this.config.get<string>('JUDGE0_URL') ?? `https://${rapidApiHost}`;
      headers['X-RapidAPI-Key'] = rapidApiKey;
      headers['X-RapidAPI-Host'] = rapidApiHost;
    } else {
      baseURL = this.config.get<string>('JUDGE0_URL') ?? 'http://localhost:2358';
      const token = this.config.get<string>('JUDGE0_AUTH_TOKEN');
      if (token) headers['X-Auth-Token'] = token;
    }

    this.http = axios.create({ baseURL, headers, timeout: 30_000 });
  }

  /**
   * Run source against test cases and aggregate the verdict.
   *  - failFast: stop at the first non-accepted case (full Submit against hidden tests).
   *  - includeIo: attach input/expected/actual to each case so the user can debug
   *    ("Run samples"). MUST stay false for hidden test cases so answers never leak.
   *
   * NOTE: runs test cases sequentially for scaffold clarity. At scale, use Judge0's
   * batch endpoint + a queue/worker pool (see docs/JUDGE-DECISION.md).
   */
  async runCases(
    source: string,
    language: Language,
    testCases: TestCaseInput[],
    limits: { timeLimitMs: number; memoryLimitKb: number },
    opts: { failFast: boolean; includeIo: boolean },
  ): Promise<RunResult> {
    const languageId = LANGUAGE_IDS[language];
    const cases: CaseResult[] = [];
    let passed = 0;
    let maxRuntimeMs = 0;
    let maxMemoryKb = 0;
    let aggregate: SubmissionStatus = SubmissionStatus.ACCEPTED;
    let aggregateMessage: string | undefined;

    for (let i = 0; i < testCases.length; i++) {
      const tc = testCases[i];
      const exec = await this.execute(source, languageId, tc, limits);
      maxRuntimeMs = Math.max(maxRuntimeMs, exec.runtimeMs ?? 0);
      maxMemoryKb = Math.max(maxMemoryKb, exec.memoryKb ?? 0);

      const ok = exec.status === SubmissionStatus.ACCEPTED;
      if (ok) passed += 1;

      cases.push({
        ordinal: tc.ordinal ?? i,
        status: exec.status,
        runtimeMs: exec.runtimeMs,
        memoryKb: exec.memoryKb,
        message: exec.message,
        ...(opts.includeIo
          ? { input: tc.input, expectedOutput: tc.expectedOutput, actualOutput: exec.stdout }
          : {}),
      });

      if (!ok && aggregate === SubmissionStatus.ACCEPTED) {
        aggregate = exec.status;
        aggregateMessage = exec.message;
        if (opts.failFast) break;
      }
    }

    return {
      status: aggregate,
      passedCount: passed,
      totalCount: testCases.length,
      runtimeMs: maxRuntimeMs || null,
      memoryKb: maxMemoryKb || null,
      message: aggregateMessage,
      cases,
    };
  }

  private async execute(
    source: string,
    languageId: number,
    tc: TestCaseInput,
    limits: { timeLimitMs: number; memoryLimitKb: number },
  ): Promise<{ status: SubmissionStatus; stdout: string; runtimeMs: number | null; memoryKb: number | null; message?: string }> {
    const body = {
      source_code: this.b64(source),
      language_id: languageId,
      stdin: this.b64(tc.input),
      expected_output: this.b64(tc.expectedOutput),
      cpu_time_limit: limits.timeLimitMs / 1000,
      memory_limit: limits.memoryLimitKb,
    };

    try {
      const { data } = await this.http.post('/submissions?base64_encoded=true&wait=true', body);
      return {
        status: this.mapStatus(data?.status?.id),
        stdout: this.decode(data?.stdout),
        runtimeMs: data?.time ? Math.round(parseFloat(data.time) * 1000) : null,
        memoryKb: data?.memory ?? null,
        message: this.decode(data?.compile_output) || this.decode(data?.stderr) || undefined,
      };
    } catch (err) {
      this.logger.error(`Judge0 execute failed: ${(err as Error).message}`);
      return { status: SubmissionStatus.RUNTIME_ERROR, stdout: '', runtimeMs: null, memoryKb: null, message: 'judge_error' };
    }
  }

  private b64(s: string): string {
    return Buffer.from(s ?? '', 'utf8').toString('base64');
  }

  private decode(s?: string | null): string {
    return s ? Buffer.from(s, 'base64').toString('utf8') : '';
  }

  // Judge0 status.id → AlgoArena verdict. See docs/JUDGE-DECISION.md.
  private mapStatus(id?: number): SubmissionStatus {
    switch (id) {
      case 3:
        return SubmissionStatus.ACCEPTED;
      case 4:
        return SubmissionStatus.WRONG_ANSWER;
      case 5:
        return SubmissionStatus.TLE;
      case 6:
        return SubmissionStatus.COMPILE_ERROR;
      case 1:
      case 2:
        return SubmissionStatus.RUNNING;
      default:
        // 7-12, 14 = runtime errors; 13 = internal error.
        return SubmissionStatus.RUNTIME_ERROR;
    }
  }
}
