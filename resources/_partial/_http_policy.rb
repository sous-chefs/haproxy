# frozen_string_literal: true

property :frontend, String, required: true, regex: /\A[A-Za-z0-9_.:-]+\z/,
                            description: 'The HTTP frontend declared earlier in this recipe'
