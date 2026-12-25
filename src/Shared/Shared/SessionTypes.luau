--!strict
-- The data about their own team that the server sends to its members.

-- "Leaving" is the short time while a team moves between servers.
export type Phase = "Lobby" | "Leaving" | "InRun"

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
