import { describe, expect, it } from 'vitest';
import {
  TEMPLATE_CONCORDIA_RULES,
  TEMPLATE_CONCORDIA_VOTE_RECORD,
  TEMPLATE_CONCORDIA_TIMELOCK,
  CONCORDIA_VOTING_CHOICES,
  TEMPLATE_CONCORDIA_RULES_PROPOSAL,
  CONCORDIA_RULES_CHOICES,
  TEMPLATE_CONCORDIA_ESCROW_ACTION,
  CONCORDIA_ESCROW_CHOICES,
  TEMPLATE_CONCORDIA_FLOW_PROPOSAL,
  TEMPLATE_CONCORDIA_FLOW_ACCEPTED_PROPOSAL,
  TEMPLATE_CONCORDIA_FLOW_ACTION,
  CONCORDIA_FLOW_CHOICES,
  ESCROW_TEMPLATES,
  CREATE_REQUEST_TEMPLATES,
  validateTemplateRegistry,
} from '../src/templates.js';

describe('optional Concordia template registry', () => {
  it('uses the separate deployment reference and exact Daml entities', () => {
    const packageId = process.env['CANTON_STREAMS_CONCORDIA_PACKAGE_ID'] ?? 'canton-streams-concordia';
    expect(TEMPLATE_CONCORDIA_RULES_PROPOSAL).toEqual({
      packageId, moduleName: 'Governance.Consent', entityName: 'MajorityRulesProposal',
    });
    expect(CONCORDIA_RULES_CHOICES).toEqual({
      acceptProposal: 'AcceptMajorityRulesProposal',
      withdrawProposal: 'WithdrawMajorityRulesProposal',
    });
    expect(TEMPLATE_CONCORDIA_ESCROW_ACTION).toEqual({
      packageId, moduleName: 'Governance.Consent', entityName: 'EscrowAction',
    });
    expect(CONCORDIA_ESCROW_CHOICES).toEqual({
      withdrawAction: 'WithdrawEscrowAction',
      resolveAction: 'ResolveEscrowAction',
      expireExecution: 'ExpireEscrowExecution',
    });
  });

  it('registers Payment Streams-owned voting rules, not the Concordia example', () => {
    const packageId = process.env['CANTON_STREAMS_CONCORDIA_PACKAGE_ID'] ?? 'canton-streams-concordia';
    expect(TEMPLATE_CONCORDIA_RULES).toEqual({ packageId, moduleName: 'Governance.Rules', entityName: 'MajorityRules' });
    expect(TEMPLATE_CONCORDIA_VOTE_RECORD).toEqual({ packageId, moduleName: 'Governance.VoteRecord', entityName: 'PrivateVoteRecord' });
    expect(TEMPLATE_CONCORDIA_TIMELOCK).toEqual({ packageId, moduleName: 'Governance.Timelock', entityName: 'MajorityTimelock' });
    expect(CONCORDIA_VOTING_CHOICES).toEqual({
      requestDecision: 'MajorityRules_RequestDecision',
      castVote: 'Voting_CastVote',
      close: 'Voting_Close',
      execute: 'Timelock_Execute',
      cancel: 'Timelock_Cancel',
      expire: 'Timelock_Expire',
    });
    expect(JSON.stringify([TEMPLATE_CONCORDIA_RULES, TEMPLATE_CONCORDIA_VOTE_RECORD, TEMPLATE_CONCORDIA_TIMELOCK]))
      .not.toContain('PrivateMajorityVote');
  });

  it('exports the owned voting registry through the public entry point', async () => {
    const sdk = await import('../src/index.js');
    expect(sdk.TEMPLATE_CONCORDIA_RULES).toEqual(TEMPLATE_CONCORDIA_RULES);
    expect(sdk.TEMPLATE_CONCORDIA_VOTE_RECORD).toEqual(TEMPLATE_CONCORDIA_VOTE_RECORD);
    expect(sdk.TEMPLATE_CONCORDIA_TIMELOCK).toEqual(TEMPLATE_CONCORDIA_TIMELOCK);
    expect(sdk.CONCORDIA_VOTING_CHOICES).toEqual(CONCORDIA_VOTING_CHOICES);
  });

  it('no longer exports the removed escrow proposal step', async () => {
    const registry: Record<string, unknown> = await import('../src/templates.js');
    expect(registry['TEMPLATE_CONCORDIA_ESCROW_PROPOSAL']).toBeUndefined();
    expect(Object.values(CONCORDIA_ESCROW_CHOICES)).not.toContain('AcceptEscrowProposal');
    expect(Object.values(CONCORDIA_ESCROW_CHOICES)).not.toContain('CancelEscrowExecution');
  });

  it('registers the governed flow entities in the same optional package', () => {
    const packageId = process.env['CANTON_STREAMS_CONCORDIA_PACKAGE_ID'] ?? 'canton-streams-concordia';
    expect(TEMPLATE_CONCORDIA_FLOW_PROPOSAL).toEqual({
      packageId, moduleName: 'Governance.Flow', entityName: 'FlowProposal',
    });
    expect(TEMPLATE_CONCORDIA_FLOW_ACCEPTED_PROPOSAL).toEqual({
      packageId, moduleName: 'Governance.Flow', entityName: 'FlowAcceptedProposal',
    });
    expect(TEMPLATE_CONCORDIA_FLOW_ACTION).toEqual({
      packageId, moduleName: 'Governance.Flow', entityName: 'FlowAction',
    });
    expect(CONCORDIA_FLOW_CHOICES).toEqual({
      acceptProposal: 'AcceptFlowProposal',
      withdrawProposal: 'WithdrawFlowProposal',
      finalizeProposal: 'FinalizeFlowProposal',
      withdrawAcceptedProposal: 'WithdrawAcceptedFlowProposal',
      withdrawAction: 'WithdrawFlowAction',
      resolveAction: 'ResolveFlowAction',
      cancelExecution: 'CancelFlowExecution',
      expireExecution: 'ExpireFlowExecution',
    });
  });

  it('does not make the optional package part of ordinary query groups', () => {
    const serialized = JSON.stringify([ESCROW_TEMPLATES, CREATE_REQUEST_TEMPLATES]);
    expect(serialized).not.toContain('Governance.Consent');
    expect(serialized).not.toContain('Governance.Flow');
    expect(() => validateTemplateRegistry()).not.toThrow();
  });
});
