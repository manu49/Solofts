import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'

export async function GET(request: Request) {
  const { searchParams, origin } = new URL(request.url)
  const code = searchParams.get('code')
  const rawNext = searchParams.get('next') ?? '/dashboard'
  const next = rawNext.startsWith('/') ? rawNext : '/dashboard'

  if (code) {
    const supabase = await createClient()
    const { error } = await supabase.auth.exchangeCodeForSession(code)
    if (!error) {
      return NextResponse.redirect(`${origin}${next}`)
    }

    // Email confirmation succeeds before this redirect, but the session can only
    // be created in the browser that signed up (e.g. Instagram's in-app browser).
    const message = encodeURIComponent('If you just confirmed your email, your account is ready. Sign in with your email and password. Otherwise the link may have expired, so request a new one.')
    return NextResponse.redirect(`${origin}/auth/error?message=${message}`)
  }

  const message = encodeURIComponent('The verification link is missing a confirmation code. Please request a new sign-in link.')
  return NextResponse.redirect(`${origin}/auth/error?message=${message}`)
}
