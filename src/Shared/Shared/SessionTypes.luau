--!strict
-- The session data the server sends to every client.

export type Phase = "Lobby" | "InRun"

export type MemberInfo = {
	userId: number,
	displayName: string,
	isHost: boolean,
	ready: boolean,
}

export type Snapshot = {
	phase: Phase,
	friendsOnly: boolean,
	-- Longest-present player first. The host is always first.
	members: { MemberInfo },
}

return nil
