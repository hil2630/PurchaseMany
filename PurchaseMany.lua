-- PurchaseMany Addon
-- Adds a quantity selector box next to vendor window to bulk purchase items

local addonName = "PurchaseMany"
local purchaseQuantity = 1
local quantityFrame = nil

-- Saved variables (will be loaded from PurchaseManyDB)
local function LoadSavedVars()
    if PurchaseManyDB and PurchaseManyDB.quantity then
        purchaseQuantity = PurchaseManyDB.quantity
    else
        PurchaseManyDB = { quantity = 1 }
    end
end

local function SaveVars()
    PurchaseManyDB = PurchaseManyDB or {}
    PurchaseManyDB.quantity = purchaseQuantity
end

-- Update button visual states
local function UpdateButtonStates()
    if not quantityFrame then return end
    
    local quantities = {1, 5, 10, 20}
    for _, qty in ipairs(quantities) do
        local btn = quantityFrame["btn" .. qty]
        if btn then
            if purchaseQuantity == qty then
                -- Highlight selected button
                btn:LockHighlight()
                btn.selected = true
            else
                btn:UnlockHighlight()
                btn.selected = false
            end
        end
    end
    
    -- Update display text
    if quantityFrame.currentText then
        quantityFrame.currentText:SetText("x" .. purchaseQuantity)
    end
end

-- Create the quantity selector frame
local function CreateQuantityFrame()
    if quantityFrame then
        return quantityFrame
    end
    
    local frameWidth = 140
    local frameHeight = 85
    
    -- Create frame parented to MerchantFrame
    quantityFrame = CreateFrame("Frame", "PurchaseManyFrame", MerchantFrame)
    quantityFrame:SetSize(frameWidth, frameHeight)
    
    -- Position to the RIGHT of the merchant frame (snapped to it)
    quantityFrame:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 2, -30)
    
    quantityFrame:SetFrameStrata("DIALOG")
    quantityFrame:SetFrameLevel(50)
    
    -- Background with gradient effect
    local bg = quantityFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.08, 0.95)
    
    -- Inner highlight
    local innerBg = quantityFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
    innerBg:SetPoint("TOPLEFT", 2, -2)
    innerBg:SetPoint("BOTTOMRIGHT", -2, 2)
    innerBg:SetColorTexture(0.12, 0.12, 0.15, 1)
    
    -- Border textures (golden WoW style)
    local borderColor = {0.6, 0.5, 0.2, 1}  -- Gold color
    
    local borderTop = quantityFrame:CreateTexture(nil, "BORDER")
    borderTop:SetColorTexture(unpack(borderColor))
    borderTop:SetPoint("TOPLEFT", 0, 0)
    borderTop:SetPoint("TOPRIGHT", 0, 0)
    borderTop:SetHeight(2)
    
    local borderBottom = quantityFrame:CreateTexture(nil, "BORDER")
    borderBottom:SetColorTexture(unpack(borderColor))
    borderBottom:SetPoint("BOTTOMLEFT", 0, 0)
    borderBottom:SetPoint("BOTTOMRIGHT", 0, 0)
    borderBottom:SetHeight(2)
    
    local borderLeft = quantityFrame:CreateTexture(nil, "BORDER")
    borderLeft:SetColorTexture(unpack(borderColor))
    borderLeft:SetPoint("TOPLEFT", 0, 0)
    borderLeft:SetPoint("BOTTOMLEFT", 0, 0)
    borderLeft:SetWidth(2)
    
    local borderRight = quantityFrame:CreateTexture(nil, "BORDER")
    borderRight:SetColorTexture(unpack(borderColor))
    borderRight:SetPoint("TOPRIGHT", 0, 0)
    borderRight:SetPoint("BOTTOMRIGHT", 0, 0)
    borderRight:SetWidth(2)
    
    -- Header with addon name
    local header = quantityFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOP", quantityFrame, "TOP", 0, -6)
    header:SetText("PurchaseMany")
    header:SetTextColor(0.4, 0.8, 1)  -- Light blue
    
    -- Subtitle
    local subtitle = quantityFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    subtitle:SetPoint("TOP", header, "BOTTOM", 0, -1)
    subtitle:SetText("Select Quantity")
    subtitle:SetTextColor(0.7, 0.7, 0.7)  -- Gray
    
    -- Current quantity display
    local currentText = quantityFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    currentText:SetPoint("TOP", subtitle, "BOTTOM", 0, -2)
    currentText:SetText("x" .. purchaseQuantity)
    currentText:SetTextColor(0.2, 1, 0.2)  -- Bright green
    quantityFrame.currentText = currentText
    
    -- Create quantity buttons in a single row
    local quantities = {1, 5, 10, 20}
    local buttonWidth = 30
    local buttonHeight = 22
    local totalButtonsWidth = (#quantities * buttonWidth) + ((#quantities - 1) * 4)
    local startX = (frameWidth - totalButtonsWidth) / 2
    
    for i, qty in ipairs(quantities) do
        local btn = CreateFrame("Button", "PurchaseManyBtn" .. qty, quantityFrame, "UIPanelButtonTemplate")
        btn:SetSize(buttonWidth, buttonHeight)
        btn:SetText(tostring(qty))
        btn.qty = qty
        
        -- Position in a single row
        btn:SetPoint("TOPLEFT", quantityFrame, "TOPLEFT", 
            startX + (i - 1) * (buttonWidth + 4), 
            -57)
        
        btn:SetScript("OnClick", function(self)
            purchaseQuantity = self.qty
            SaveVars()
            UpdateButtonStates()
        end)
        
        -- Tooltip
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Buy " .. self.qty .. " per right-click", 1, 1, 1)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
        end)
        
        quantityFrame["btn" .. qty] = btn
    end
    
    -- Initialize button states
    UpdateButtonStates()
    
    return quantityFrame
end

-- Hook into item button clicks (right-click to buy)
local function HookItemButtons()
    local itemsPerPage = MERCHANT_ITEMS_PER_PAGE or 12
    
    for i = 1, itemsPerPage do
        local itemButton = _G["MerchantItem" .. i .. "ItemButton"]
        
        if itemButton and not itemButton.PurchaseManyHooked then
            -- Hook right-click (which is the default buy action)
            itemButton:HookScript("OnClick", function(self, button)
                if button == "RightButton" and purchaseQuantity > 1 then
                    local currentPage = MerchantFrame.page or 1
                    local merchantIndex = i + (currentPage - 1) * itemsPerPage
                    
                    local name = GetMerchantItemInfo(merchantIndex)
                    if name then
                        -- First purchase already happened from the original handler
                        -- Now buy additional items
                        C_Timer.After(0.1, function()
                            for j = 2, purchaseQuantity do
                                BuyMerchantItem(merchantIndex)
                            end
                        end)
                    end
                end
            end)
            itemButton.PurchaseManyHooked = true
        end
    end
end

-- Show the quantity frame
local function ShowQuantityFrame()
    if not MerchantFrame or not MerchantFrame:IsVisible() then
        return
    end
    
    if not quantityFrame then
        CreateQuantityFrame()
    end
    
    -- Reset to 1 every time vendor opens (safety measure)
    purchaseQuantity = 1
    
    if quantityFrame then
        quantityFrame:Show()
        UpdateButtonStates()
    end
end

-- Hide the quantity frame
local function HideQuantityFrame()
    if quantityFrame then
        quantityFrame:Hide()
    end
end

-- Event frame
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        LoadSavedVars()
        print("|cFF00FF00PurchaseMany|r loaded! Right-click items at vendors to buy in bulk.")
        
    elseif event == "MERCHANT_SHOW" then
        -- Small delay to ensure MerchantFrame is ready
        C_Timer.After(0.05, function()
            ShowQuantityFrame()
            HookItemButtons()
        end)
        
    elseif event == "MERCHANT_CLOSED" then
        HideQuantityFrame()
    end
end)
