local NPCService = {}

function NPCService:Init(context)
    self._context = context
end

function NPCService:GetRandomCustomerLine()
    local customers = self._context.NPCDialogue.Customers
    local customer = customers[math.random(1, #customers)]
    local line = customer.Lines[math.random(1, #customer.Lines)]
    return customer.Name, line
end

function NPCService:GetRandomReview()
    local reviews = self._context.NPCDialogue.Reviews
    return reviews[math.random(1, #reviews)]
end

return NPCService
