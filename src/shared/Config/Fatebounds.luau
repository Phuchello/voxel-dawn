--!strict

export type FateboundTier = {
	RequiredPieces: number,
	Description: string,
	Value: number,
}

export type FateboundDef = {
	Id: string,
	DisplayName: string,
	Summary: string,
	Tier2: FateboundTier,
	Tier3: FateboundTier,
}

local Fatebounds: { [string]: FateboundDef } = {
	Split = table.freeze({
		Id = "Split",
		DisplayName = "Split Shot",
		Summary = "Tách tia đạn khi trúng mục tiêu để dọn bầy zombie.",
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Đạn trúng tách thành 2 tia phụ gây 45% sát thương.",
			Value = 0.45,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Tia phụ gây 75% sát thương và xuyên thêm 1 mục tiêu.",
			Value = 0.75,
		}),
	}),
	Twinfire = table.freeze({
		Id = "Twinfire",
		DisplayName = "Twinfire",
		Summary = "Cơ hội bắn thêm một phát miễn phí ngay sau phát bắn gốc.",
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "25% cơ hội bắn thêm 1 phát echo.",
			Value = 0.25,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "50% cơ hội bắn thêm 1 phát echo kèm đầy đủ hiệu ứng.",
			Value = 0.5,
		}),
	}),
	Blast = table.freeze({
		Id = "Blast",
		DisplayName = "Blast",
		Summary = "Tạo vụ nổ lan khi kết liễu quái hoặc trúng chí mạng.",
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Nổ bán kính 8 studs gây 60% sát thương đòn đánh.",
			Value = 8,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Nổ bán kính 12 studs gây 95% sát thương và đẩy lùi nhẹ.",
			Value = 12,
		}),
	}),
	Vampiric = table.freeze({
		Id = "Vampiric",
		DisplayName = "Vampiric",
		Summary = "Hồi phục máu dựa trên sát thương gây ra.",
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Hút 4% sát thương gây ra thành máu.",
			Value = 0.04,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Hút 8% sát thương và chuyển phần dư thành khiên tạm.",
			Value = 0.08,
		}),
	}),
}

return table.freeze(Fatebounds)
